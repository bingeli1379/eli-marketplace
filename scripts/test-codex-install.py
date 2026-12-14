"""Check the installed Codex catalog without sending a model request."""

import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from threading import Timer


root = Path(__file__).resolve().parents[1]
market = json.loads((root / ".agents/plugins/marketplace.json").read_text())
expected = {}
manual = set()
for plugin in market["plugins"]:
    for skill in (root / plugin["source"]["path"] / "skills").glob("*/SKILL.md"):
        name = f"{plugin['name']}:{skill.parent.name}"
        expected[name] = skill
        if re.search(r"^disable-model-invocation:[ \t]*true\b", skill.read_text().split("\n---\n", 1)[0], re.M):
            manual.add(name)

with tempfile.TemporaryDirectory() as work:
    env = dict(os.environ, CODEX_HOME=work)

    def codex(*args):
        return subprocess.check_output(["codex", *args], cwd=work, env=env, text=True, timeout=60)

    codex("plugin", "marketplace", "add", str(root))
    installer = root / "scripts/install-codex.py"
    first = [sys.executable, installer, "sdd-vue"]
    subprocess.check_output(first, cwd=work, env=env, timeout=60)
    installed = json.loads(codex("plugin", "list", "--json", "-m", market["name"]))["installed"]
    if {row["name"] for row in installed if row["enabled"]} != {"sdd", "sdd-vue"}:
        raise SystemExit("Stack install did not bring in exactly its declared dependencies")
    if subprocess.check_output(first, cwd=work, env=env, timeout=60):
        raise SystemExit("Repeated install changed the existing plugin set")
    print("PASS stack dependency and repeat install")
    names = [plugin["name"] for plugin in market["plugins"]]
    subprocess.check_output([sys.executable, installer, *names], cwd=work, env=env, timeout=90)

    repo = Path(work) / "example"
    config = json.loads((root / "plugins/knowledge-generator/tests/fixtures/acme.config.json").read_text())
    config["paths"]["repo"] = str(repo)
    cfg = Path(work) / "knowledge.config.json"
    cfg.write_text(json.dumps(config))
    renderer = root / "plugins/knowledge-generator/scripts/render.py"
    subprocess.check_output([sys.executable, renderer, "--config", cfg, "--codex", "--write"], env=env)
    subprocess.check_call(["git", "init", "-q", repo])
    prompt = json.loads(codex("debug", "prompt-input"))
    visible = set()
    for message in prompt:
        for item in message.get("content", []):
            text = item.get("text", "")
            if "<skills_instructions>" in text:
                visible.update(re.findall(r"^- ([^\s:]+:[^\s:]+):", text, re.M))

    kit = {p.parent.name for p in (repo / ".claude/skills").glob("*/SKILL.md")}
    reader = "acme-knowledge"
    kit_prompt = subprocess.check_output(["codex", "debug", "prompt-input"], cwd=repo, env=env, text=True, timeout=60)
    if f"- {reader}:" not in kit_prompt or any(f"- {skill}:" in kit_prompt for skill in kit):
        raise SystemExit("Generated kit leaked into implicit selection or reader missing")

    requests = [
        {"id": 1, "method": "initialize", "params": {"clientInfo": {"name": "catalog-test", "version": "1"}}},
        {"id": 2, "method": "skills/list", "params": {"cwds": [str(repo)], "forceReload": True}},
    ]
    with subprocess.Popen(["codex", "app-server"], cwd=work, env=env, text=True,
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE) as server:
        timeout = Timer(30, server.kill)
        timeout.start()
        try:
            for request in requests:
                server.stdin.write(json.dumps(request) + "\n")
                server.stdin.flush()
                for line in server.stdout:
                    response = json.loads(line)
                    if response.get("id") == request["id"]:
                        if "error" in response:
                            raise SystemExit(response["error"])
                        break
                else:
                    raise SystemExit(f"No response for {request['method']}")
        finally:
            timeout.cancel()
            server.terminate()
    catalog = response["result"]["data"][0]
    if catalog["errors"]:
        raise SystemExit(catalog["errors"])
    enabled = {s["name"] for s in catalog["skills"] if s["enabled"]}
    if not kit or not (kit | {reader}) <= enabled:
        raise SystemExit(f"Missing generated skills: {(kit | {reader}) - enabled}")
    print(f"PASS generated kit: {len(kit)} manual, reader implicit")
    installed = {s["name"]: Path(s["path"]) for s in catalog["skills"]
                 if s["enabled"] and (s.get("pluginId") or "").endswith("@" + market["name"])}
    if installed.keys() != expected.keys() or not installed:
        raise SystemExit(f"Picker mismatch: {sorted(installed.keys() ^ expected.keys())}")
    for name, path in installed.items():
        if path.read_bytes() != expected[name].read_bytes():
            raise SystemExit(f"Installed skill differs: {name}")
    if visible & expected.keys() != expected.keys() - manual:
        raise SystemExit(f"Implicit selection mismatch: {sorted((expected.keys() - visible) ^ manual)}")
    roots = {name.split(":")[0]: path.parents[2] for name, path in installed.items()}
    roles = preloads = 0
    for source in sorted(root.glob("plugins/sdd*/agents/*.md")):
        plugin = source.parents[1].name
        role = roots[plugin] / "agents" / source.name
        if role.read_bytes() != source.read_bytes():
            raise SystemExit(f"Role mismatch: {role}")
        roles += 1
        header = role.read_text().split("\n---\n", 1)[0]
        eager = re.search(r"^skills:[ \t]*\n((?:[ \t]+- .+\n?)+)", header, re.M)
        if not eager:
            if role.name != "orchestrator.md":
                raise SystemExit(f"No readable preloads: {role}")
            continue
        for line in eager[1].splitlines():
            skill = line.strip()[2:].strip()
            matches = {f"{owner}:{skill}" for owner in {plugin, "sdd"}} & visible
            if len(matches) != 1:
                raise SystemExit(f"{role}: expected one enabled preload for {skill}, found {matches}")
            preloads += 1
    print(f"PASS Codex role files: {roles}, resolved preloads: {preloads}")
    print(f"PASS Codex picker: {len(installed)} enabled, {len(manual)} manual, {len(installed) - len(manual)} implicit")

    sessions = Path(work) / "sessions"
    sessions.mkdir(exist_ok=True)
    parent = sessions / "parent.jsonl"
    stamp = "2026-01-01T16:00:00Z"
    skill = {"type": "message", "role": "user", "id": "example",
             "content": [{"text": "<skill>\n<name>sdd:quick</name>\n<path>/fixture/SKILL.md</path>\nexample\n</skill>"}]}
    call = {"type": "item_completed", "item": {"type": "McpToolCall", "server": "fixture", "id": "m1",
                                              "tool": "lookup", "arguments": {"secret": "never-print-this"}}}
    command = {"type": "item_completed", "item": {"type": "CommandExecution", "command": ["sh", "-c", "pytest"],
                                                 "duration": {"secs": 40, "nanos": 0}}}
    read = {"type": "read", "path": str(installed["sdd:quick"])}
    events_read = [
        {"type": "event_msg", "payload": {"type": "item_completed", "item": {
            "type": "CommandExecution", "id": f"read-{code}", "exit_code": code,
            "parsed_cmd": [read, read, {"type": "search", "path": read["path"]}]}}}
        for code in [0, 1]
    ]
    for thread, owner in [("parent", None), ("impl-frontend", "parent"), ("other", "unrelated")]:
        events = [
            {"type": "session_meta", "payload": {"id": thread, "parent_thread_id": owner, "agent_path": thread}},
            {"type": "response_item", "payload": skill},
            {"type": "event_msg", "payload": call},
            {"type": "event_msg", "payload": command},
            *events_read,
        ]
        with (sessions / f"{thread}.jsonl").open("w") as stream:
            for event in events:
                print(json.dumps({"timestamp": stamp, **event}), file=stream)
    for job, minute in [("review-api-1", 1), ("review-security-1", 1), ("fix-review-api-1", 3), ("review-api-2", 5)]:
        header = {"type": "session_meta", "timestamp": f"2026-01-01T16:0{minute}:00Z",
                  "payload": {"id": job, "parent_thread_id": "parent", "agent_path": "/root/" + job}}
        end = {"type": "event_msg", "timestamp": f"2026-01-01T16:0{minute + 1}:00Z", "payload": {}}
        (sessions / f"{job}.jsonl").write_text(json.dumps(header) + "\n" + json.dumps(end) + "\n")
    collector = roots["prompt-workflow"] / "skills/usage-audit/scripts/collect-codex.py"
    evidence = subprocess.check_output([sys.executable, collector], env=env, cwd=work, text=True, timeout=70)
    usage = json.loads(evidence)
    if (usage["explicit_skill_events"] != {"sdd:quick": 1} or usage["completed_mcp_events"] != {"fixture": 1}
            or "never-print-this" in evidence or usage["unavailable"] or not usage["start"].endswith("+08:00")):
        raise SystemExit("Unexpected Codex usage counts, coverage, timezone or leaked arguments")
    reads = {s["name"]: s["observed_reads"] for s in usage["enabled_skills"] if s["observed_reads"]}
    if reads != {"sdd:quick": 1}:
        raise SystemExit(f"Unexpected skill file reads: {reads}")
    timing = roots["sdd"] / "scripts/run-timing.py"
    report = subprocess.check_output([sys.executable, timing, parent], env=env, cwd=work, text=True)
    if "frontend" not in report or "other" in report or "pytest" not in report:
        raise SystemExit("Incorrect child selection or missing command timing")
    if "over 2 round(s)" not in report or "Phase 1 impl" not in report or "fix-review-api-1 1.0" not in report:
        raise SystemExit(f"Unexpected review/fix grouping: {report}")
    print("PASS retained session usage and timing")
