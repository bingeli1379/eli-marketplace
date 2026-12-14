"""Count explicit skill injections, observed skill reads and completed MCP events in retained local Codex sessions."""

from collections import Counter
from datetime import datetime, timedelta, timezone
import json
import os
from pathlib import Path
import re
import subprocess
from threading import Timer

home = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex")
taipei = timezone(timedelta(hours=8))
unavailable = []
skills = Counter()
reads = Counter()
servers = Counter()
seen = set()
start = end = None
files = invalid = 0

for path in (home / "sessions").rglob("*.jsonl"):
    try:
        with path.open(encoding="utf-8") as stream:
            files += 1
            for line in stream:
                try:
                    event = json.loads(line)
                    stamp = datetime.fromisoformat(event["timestamp"].replace("Z", "+00:00")).astimezone(taipei)
                    payload = event["payload"]
                    kind = event["type"]
                    if not isinstance(payload, dict):
                        raise ValueError
                except (ValueError, KeyError, TypeError, AttributeError):
                    invalid += 1
                    continue
                start = min(start or stamp, stamp)
                end = max(end or stamp, stamp)
                if kind == "response_item" and payload.get("type") == "message" and payload.get("role") == "user":
                    for part in payload.get("content") or []:
                        if not isinstance(part, dict) or not isinstance(part.get("text"), str):
                            continue
                        match = re.fullmatch(r"<skill>\s*<name>([^<]+)</name>\s*<path>[^<]+</path>.*</skill>\s*",
                                             part.get("text") or "", re.S)
                        if match:
                            name = match[1]
                            key = ("skill", payload.get("id") or event["timestamp"], name)
                            if key not in seen:
                                seen.add(key)
                                skills[name] += 1
                elif kind == "event_msg" and payload.get("type") == "item_completed":
                    item = payload.get("item") or {}
                    if not isinstance(item, dict):
                        continue
                    if item.get("type") == "CommandExecution" and item.get("exit_code") == 0:
                        for part in item.get("parsed_cmd") or []:
                            if not isinstance(part, dict) or part.get("type") != "read":
                                continue
                            target = Path(part.get("path") or "")
                            if target.name != "SKILL.md":
                                continue
                            if not target.is_absolute():
                                if not item.get("cwd"):
                                    continue
                                target = Path(item["cwd"]) / target
                            target = os.path.normpath(target)
                            key = ("read", item.get("id") or event["timestamp"], target)
                            if key not in seen:
                                seen.add(key)
                                reads[target] += 1
                    elif item.get("type") == "McpToolCall" and item.get("server"):
                        key = ("mcp", item.get("id") or event["timestamp"], item["server"], item.get("tool"))
                        if key not in seen:
                            seen.add(key)
                            servers[item["server"]] += 1
    except (OSError, UnicodeError) as exc:
        unavailable.append(f"{path.name}: {type(exc).__name__}")

if not start:
    unavailable.append("No dated session events")
if invalid:
    unavailable.append(f"{invalid} malformed records skipped")

catalog = []
try:
    with subprocess.Popen(["codex", "app-server"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL, text=True) as server:
        timeout = Timer(30, server.kill)
        timeout.start()
        try:
            for i, (method, params) in enumerate([
                ("initialize", {"clientInfo": {"name": "usage-audit", "version": "1"}}),
                ("skills/list", {"cwds": [os.getcwd()], "forceReload": True}),
            ], 1):
                server.stdin.write(json.dumps({"id": i, "method": method, "params": params}) + "\n")
                server.stdin.flush()
                for line in server.stdout:
                    reply = json.loads(line)
                    if reply.get("id") == i:
                        result = reply["result"]
                        break
                else:
                    raise ValueError("No response")
        finally:
            timeout.cancel()
            server.terminate()
    listing = result["data"][0]
    if listing["errors"]:
        unavailable.append("Partial skill catalog")
    for entry in listing["skills"]:
        if entry["enabled"]:
            catalog.append({"name": entry["name"], "owner": entry.get("pluginId") or entry["scope"],
                            "observed_reads": reads[os.path.normpath(entry["path"])]})
except (OSError, ValueError, KeyError, TypeError, IndexError) as exc:
    unavailable.append(f"skills/list: {type(exc).__name__}")

mcp = {}
try:
    rows = json.loads(subprocess.check_output(["codex", "mcp", "list", "--json"], timeout=30, stderr=subprocess.DEVNULL))
    mcp = {row["name"]: row["enabled"] for row in rows}
except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError) as exc:
    unavailable.append(f"mcp list: {type(exc).__name__}")

print(json.dumps({"files": files, "start": start, "end": end, "unavailable": unavailable,
                  "enabled_skills": catalog, "explicit_skill_events": skills,
                  "configured_mcp": mcp, "completed_mcp_events": servers}, default=str, ensure_ascii=False))
