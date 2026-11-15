#!/usr/bin/env python3
"""Collect the installed inventory and the observed usage for a toolset audit.

Emits one JSON object on stdout. It measures and reports; it changes nothing.

Sources, and why more than one is needed — each is incomplete on its own:

  ~/.claude.json  skillUsage    lifetime per-skill counts. Used skills ONLY: it holds no
                                zero-count entry, so it is a numerator and can never
                                supply the "installed but never fired" set. It DOES count a
                                skill a dispatched subagent invoked, so a plugin used only
                                from inside an agent still reads as fired — verified against
                                `sdd:conventional-commits`, whose 6 lifetime calls are 6
                                sidechain invocations and no main-thread one. Re-deriving
                                counts from transcripts to "catch" subagent use therefore
                                fixes nothing and loses the lifetime span.
                  toolUsage     built-in tools only, and observed stale. Not relied on.
                  mcpServers    user-scoped MCP servers (the denominator's first part).
                  projects[]    per-project mcpServers / enabledMcpjsonServers (second part).
  installed_plugins.json        the authoritative installed set: <plugin>@<marketplace> and the
                                installPath of the version in force. The marketplaces/ tree is a
                                catalogue of what is OFFERED, so it is never scanned.
  <installPath>/.mcp.json       MCP servers shipped by installed plugins (third part) — these
                                never appear in ~/.claude.json, and the manifest is `.mcp.json`
                                or `mcp.json`, wrapped in "mcpServers" or not.
  ~/.claude/projects/**/*.jsonl transcripts: the only per-MCP-tool call record, plus the
                                recency and per-project spread the counters do not carry.
                                Rotated, so its counts are a recent window, not a lifetime.
  ~/.claude/settings*.json      enabledPlugins: which installed plugins are actually loaded. A
                                plugin switched off still has its files in the install path, so
                                without this every disabled plugin is billed for descriptions it
                                no longer puts in context.
  <skill>/SKILL.md frontmatter  disable-model-invocation: a command-only skill is absent from the
                                model's skill listing entirely, so its description costs nothing
                                per turn. Counting it inflates exactly the number this audit exists
                                to produce.

These are Claude Code internals and may be renamed by a release. Every one is read
defensively: a missing source is reported in `unavailable`, never silently skipped.
"""
import json, os, re, sys, glob
from collections import Counter, defaultdict

HOME = os.path.expanduser("~")
CONFIG = os.path.join(HOME, ".claude.json")
PROJECTS = os.path.join(HOME, ".claude", "projects")

out = {"unavailable": [], "coverage": {}}


def load_config():
    try:
        with open(CONFIG) as f:
            return json.load(f)
    except Exception as e:
        out["unavailable"].append(f"~/.claude.json unreadable ({e.__class__.__name__})")
        return {}


cfg = load_config()

# ---- skills: lifetime counts (numerator only — no zero entries exist here) ----
skill_usage = cfg.get("skillUsage")
if skill_usage is None:
    out["unavailable"].append("skillUsage key absent — skill counts unavailable")
    skill_usage = {}
out["skills_used"] = {
    k: {"count": v.get("usageCount", 0), "last_used_ms": v.get("lastUsedAt")}
    for k, v in skill_usage.items()
}

# ---- what is actually installed ----
# `installed_plugins.json` is the authority, and the only one. The `marketplaces/` tree is the
# catalogue of everything a marketplace OFFERS, installed or not, so scanning it reports plugins
# the user never installed as unused and recommends removing what they do not have. Each entry
# keys on `<plugin>@<marketplace>` and carries the `installPath` of the version in force, which
# also removes any need to pick a version out of the cache by hand.
INSTALLED = os.path.join(HOME, ".claude", "plugins", "installed_plugins.json")

# Installed and enabled are two different states, and only the enabled one costs anything. A plugin
# switched off in settings keeps every file in its install path, so a scan of that path bills it for
# descriptions it no longer puts in context — the largest single row of a real run turned out to be
# a plugin the user had already disabled. Only an explicit `false` disables: a plugin absent from
# the map has never been touched by the toggle and is loaded normally.
disabled = set()
for fn in ("settings.json", "settings.local.json"):   # local last: it overrides
    path = os.path.join(HOME, ".claude", fn)
    try:
        with open(path) as f:
            for key, on in (json.load(f).get("enabledPlugins") or {}).items():
                disabled.discard(key) if on else disabled.add(key)
    except FileNotFoundError:
        continue
    except Exception as e:
        out["unavailable"].append(
            f"~/.claude/{fn} unreadable ({e.__class__.__name__}) — disabled plugins cannot be "
            "excluded, so their descriptions are counted as a cost they may not have")

plugins = {}          # "<plugin>@<marketplace>" -> {"plugin","marketplace","path"}
try:
    with open(INSTALLED) as f:
        for key, entries in (json.load(f).get("plugins") or {}).items():
            entry = entries[0] if isinstance(entries, list) and entries else entries
            if not isinstance(entry, dict) or not entry.get("installPath"):
                continue
            name, _, market = key.partition("@")
            plugins[key] = {"plugin": name, "marketplace": market, "path": entry["installPath"],
                            "enabled": key not in disabled}
except Exception as e:
    out["unavailable"].append(
        f"installed_plugins.json unreadable ({e.__class__.__name__}) — nothing can be called unused, "
        "since the installed set is unknown")
# A model-selectable skill's `description` sits in context on every request, while its body is
# lazy-loaded — so a skill that never fires costs its description length, every turn, forever.
# A command-only one is not in that listing at all; `skill_facts` below returns 0 for it.
# That length is the cost of keeping it, and it is what a prune should be ranked by: a plugin with
# thirty terse skills can be cheaper than one with six verbose ones.
FRONTMATTER = re.compile(r"^---\s*$(.*?)^---\s*$", re.S | re.M)
DESCRIPTION = re.compile(r"^description:\s*(.*?)(?=^[\w-]+:|\Z)", re.S | re.M)
COMMAND_ONLY = re.compile(r"^disable-model-invocation:\s*true\s*$", re.M | re.I)


def skill_facts(path):
    """(description_chars, command_only) for one SKILL.md.

    `disable-model-invocation: true` keeps the skill out of the model's skill listing altogether —
    it is reachable only as `/plugin:skill` — so its description is never in context and its
    per-turn charge is zero, however long the text is. Reporting its length as a cost recommends
    pruning something that already costs nothing, and it hides where the real charge sits. Matched
    inside the frontmatter block only: a skill whose BODY discusses the flag (this plugin has
    several) must not be read as setting it."""
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            block = FRONTMATTER.search(f.read())
        if not block:
            return 0, False
        if COMMAND_ONLY.search(block.group(1)):
            return 0, True
        found = DESCRIPTION.search(block.group(1))
        return (len(found.group(1).strip()) if found else 0), False
    except Exception:
        return 0, False


skills_installed = {}
for key, meta in plugins.items():
    if not meta["enabled"]:
        continue
    for path in glob.glob(os.path.join(meta["path"], "skills", "*", "SKILL.md")):
        name = f'{meta["plugin"]}:{os.path.basename(os.path.dirname(path))}'
        chars, cmd_only = skill_facts(path)
        skills_installed[name] = {"owner": key, "description_chars": chars,
                                  "command_only": cmd_only}
for path in glob.glob(os.path.join(HOME, ".claude", "skills", "*", "SKILL.md")):
    chars, cmd_only = skill_facts(path)
    skills_installed.setdefault(os.path.basename(os.path.dirname(path)),
                                {"owner": "(personal)", "description_chars": chars,
                                 "command_only": cmd_only})
if not skills_installed:
    out["unavailable"].append(
        "no SKILL.md found under any install path — skills reported usage-only, unused ones cannot be named")
out["skills_installed"] = skills_installed
out["disabled_plugins"] = sorted(disabled)
# The skills shipped inside the CLI itself are model-selectable and charge their descriptions on
# every turn exactly as a plugin's do, but they live in the compiled binary rather than on disk, so
# no source read here can enumerate them. Two things follow and both are reported, never assumed:
# every total below covers plugin and personal skills only, and a built-in's name arrives in
# `skills_used` with no install behind it, so it counts as used while never entering the denominator.
# Scraping the binary for them would go stale on the next release while still printing a number,
# which is worse than naming the gap.
out["unavailable"].append(
    "built-in skills are shipped inside the CLI binary, not on disk — they cannot be enumerated, so "
    "every description-cost total covers plugin and personal skills only")

# ---- MCP servers declared: user scope + project scope + plugin-shipped ----
# Each entry records the scope AND the concrete place it came from, because the scope alone does
# not tell the reader how to remove it: "project" is unactionable until you know which project,
# and "plugin" until you know which plugin under which marketplace.
declared = {}
for name in (cfg.get("mcpServers") or {}):
    declared[name] = {"scope": "user", "where": "~/.claude.json"}
for proj, pcfg in (cfg.get("projects") or {}).items():
    for name in (pcfg.get("mcpServers") or {}):
        declared.setdefault(name, {"scope": "project", "where": proj})
    for name in (pcfg.get("enabledMcpjsonServers") or []):
        declared.setdefault(name, {"scope": "project", "where": proj})
def plugin_servers(plugin_dir):
    """Server names a plugin declares, across the manifest shapes seen in practice: the file is
    `.mcp.json` or `mcp.json`, and its contents are either {"mcpServers": {...}} or the server map
    itself. Assuming one shape drops the others silently — they simply never appear in the
    denominator, which reads exactly like a plugin that ships no MCP server at all."""
    for fn in (".mcp.json", "mcp.json"):
        path = os.path.join(plugin_dir, fn)
        if not os.path.isfile(path):
            continue
        with open(path) as f:
            j = json.load(f)
        if not isinstance(j, dict):
            raise ValueError("manifest is not an object")
        inner = j.get("mcpServers")
        if isinstance(inner, dict):
            return list(inner), path
        # a bare map: values are server configs, recognised by the keys a config carries
        if all(isinstance(v, dict) and ({"command", "url", "type"} & set(v)) for v in j.values()) and j:
            return list(j), path
        raise ValueError(f"unrecognised manifest shape, top-level keys: {sorted(j)[:5]}")
    return [], None


# Every plugin, disabled ones included: a disabled plugin costs no skill descriptions, but its
# MCP server may still appear in the window, and dropping it here would leave that server with
# scope "observed" — the one scope for which the report cannot name a removal path.
plugins_declaring_mcp = set()
for key, meta in plugins.items():
    try:
        names, path = plugin_servers(meta["path"])
    except Exception as e:
        out["unavailable"].append(
            f"{key}: MCP manifest unreadable ({e}) — its servers are missing from the declared set")
        continue
    if names:
        plugins_declaring_mcp.add(key)
    for name in names:
        declared.setdefault(name, {"scope": "plugin", "where": meta["path"],
                                   "manifest": os.path.basename(path) if path else None,
                                   "plugin": meta["plugin"],
                                   "marketplace": meta["marketplace"]})

def plugin_components(plugin_dir):
    """Which component directories a plugin ships besides skills — disclosure, never a verdict.

    An empty result means only that nothing recognised is on disk, NOT that the plugin ships
    nothing: the three LSP plugins here hold a README and a LICENSE and nothing else, their
    capability declared somewhere this scan does not reach. So a zero-skill plugin earns a verdict
    only from what IS measurable — an MCP server it declares — and everything else is left
    unjudged with its contents listed. Whitelisting component directories and reading an empty
    list as "nothing here" would have retired all three."""
    return sorted(c for c in ("commands", "agents", "hooks")
                  if os.path.isdir(os.path.join(plugin_dir, c)))


# `declared` stays internal: `mcp_servers` below is the only shape the report consumes.

# ---- transcripts: per-tool calls, recency, project spread ----
files = glob.glob(os.path.join(PROJECTS, "**", "*.jsonl"), recursive=True)
if not files:
    out["unavailable"].append("no transcripts under ~/.claude/projects — MCP tool counts unavailable")

TOOL_RE = re.compile(r'"name":"(mcp__[^"]+)"')
# The window is bounded by the messages, never by file mtime. A transcript is appended to, so its
# mtime is when the session ENDED — a range built from mtimes reports the window as beginning when
# the oldest session finished rather than when it started, and on this machine that hid 24 of 55
# days. A zero over the window is what every Remove verdict rests on, so a window reported narrower
# than it was makes that zero look like weaker evidence than it is.
TS_RE = re.compile(r'"timestamp":"([^"]+)"')
tool_counts = Counter()
tool_projects = defaultdict(set)
stamps = []
undated = 0
for path in files:
    project = os.path.basename(os.path.dirname(path))
    try:
        first_ts = None
        last_line = None
        with open(path, errors="replace") as f:
            for line in f:
                if first_ts is None:
                    found = TS_RE.search(line)
                    if found:
                        first_ts = found.group(1)
                last_line = line
                if "mcp__" not in line:
                    continue
                for name in TOOL_RE.findall(line):
                    tool_counts[name] += 1
                    tool_projects[name].add(project)
        last_ts = TS_RE.search(last_line) if last_line else None
        stamps += [t for t in (first_ts, last_ts.group(1) if last_ts else None) if t]
        if first_ts is None:
            undated += 1
    except Exception:
        out["unavailable"].append(f"unreadable transcript: {path}")

def canonical_server(raw):
    """A plugin-shipped server appears in a tool name as `plugin_<plugin>_<server>` while the
    manifest declares it as `<server>`. Left unnormalized, every plugin MCP server looks
    both undeclared and unused at once."""
    return raw.split("_", 2)[2] if raw.startswith("plugin_") and raw.count("_") >= 2 else raw


tools_observed = {
    name: {
        "count": c,
        "projects": len(tool_projects[name]),
        "server": canonical_server(name.split("__")[1]),
    }
    for name, c in tool_counts.items()
}

# server-level roll-up: the only granularity where both halves exist. A declared server's
# individual tools are knowable only by connecting to it, so a tool that never fired cannot
# be named — only a server that never fired can.
server_counts = Counter()
for name, meta in tools_observed.items():
    server_counts[meta["server"]] += meta["count"]
# A project-scoped server is only loaded inside its own project, so its call count is only
# evidence if the window actually contains sessions from there. Zero calls over a window with
# zero sessions says nothing at all — and reads identically to a server nobody wants.
for name, meta in declared.items():
    if meta.get("scope") != "project":
        continue
    # Ask first whether the project itself still exists. A declaration pointing at a directory
    # that is absent cannot load while it stays absent, so its zero is a verdict — dead config left
    # behind in ~/.claude.json — not a measurement gap. It says nothing about WHY the path is gone:
    # a deleted project and an unmounted volume look identical from here, so the report states the
    # absence and leaves the cause to the user who knows it. Without this
    # the run reports "cannot be measured" for something decidable by one stat call, and hands
    # over a removal command that cannot even run (there is no directory to cd into).
    meta["project_exists"] = os.path.isdir(meta["where"])
    # The transcript directory is the project path with its separators replaced, so build the
    # slug from whatever separator this platform uses rather than assuming "/". When no such
    # directory exists the count is unknowable, NOT zero: reporting 0 there is indistinguishable
    # from a project genuinely never opened, and would retire a server on evidence never taken.
    slug = re.sub(r"[\\/:]", "-", meta["where"])
    project_dir = os.path.join(PROJECTS, slug)
    if os.path.isdir(project_dir):
        meta["project_sessions"] = len(glob.glob(os.path.join(project_dir, "*.jsonl")))
    else:
        meta["project_sessions"] = None
        if meta["project_exists"]:
            out["unavailable"].append(
                f"no transcript directory for {meta['where']} — server '{name}' cannot be measured, "
                "so it gets no verdict")

out["mcp_servers"] = {
    s: {
        "count": server_counts.get(s, 0),
        **declared.get(s, {"scope": "observed", "where": None}),
    }
    for s in set(declared) | set(server_counts)
}
# Emitted as YYYY-MM-DD, the form the report prints: an ISO-8601 timestamp sorts lexically in
# chronological order, so the conversion the report would otherwise redo every run happens here once.
out["coverage"] = {
    "transcript_files": len(files),
    "window_start": min(stamps)[:10] if stamps else None,
    "window_end": max(stamps)[:10] if stamps else None,
    "files_without_timestamp": undated,
}

# ---- rollup: everything the report renders, computed once and here ----
# The per-plugin arithmetic is the same every run, so it belongs in the script rather than being
# re-derived per run — the same reason the collection is not composed inline. What is left to
# judgement is which recommendation a row earns, not how many skills or characters it holds.
CHARS_PER_TOKEN = 3.5     # rough, and only ever used for an order-of-magnitude comparison

fired = {name for name in out["skills_used"] if name in skills_installed}
personal_fired = {n for n in fired if skills_installed[n]["owner"] == "(personal)"}

server_calls_by_plugin = {}
for meta in out["mcp_servers"].values():
    if meta.get("scope") == "plugin":
        key = f'{meta["plugin"]}@{meta["marketplace"]}'
        server_calls_by_plugin[key] = server_calls_by_plugin.get(key, 0) + meta["count"]

rollup = {}
for name, meta in skills_installed.items():
    owner = meta["owner"]
    row = rollup.setdefault(owner, {"installed": 0, "fired": 0, "never_fired": 0,
                                    "never_fired_command_only": 0, "description_chars": 0,
                                    "all_description_chars": 0,
                                    "shadowed_by_personal": 0, "shadowed_skills": [],
                                    "other_components": [], "declares_mcp": False,
                                    "path_exists": True,
                                    "server_calls": server_calls_by_plugin.get(owner, 0)})
    row["installed"] += 1
    row["all_description_chars"] += meta["description_chars"]
    if name in fired:
        row["fired"] += 1
        continue
    row["never_fired"] += 1
    row["never_fired_command_only"] += 1 if meta["command_only"] else 0
    row["description_chars"] += meta["description_chars"]
    # a plugin skill whose bare name is also installed personally, where that copy is the one firing
    if owner != "(personal)" and name.split(":")[-1] in personal_fired:
        row["shadowed_by_personal"] += 1
        row["shadowed_skills"].append(name)

# Built from skills_installed alone, the rollup has no row for a plugin that ships no skill — so a
# plugin reached entirely through its MCP server or its commands was absent from the plugin
# inventory altogether and could be given no verdict. On this machine that dropped
# an MCP-only plugin with 41 calls out of the table entirely. Every enabled plugin gets a
# row; the zero-skill ones are judged on `server_calls` and `other_components` instead.
for key, meta in plugins.items():
    if not meta["enabled"]:
        continue
    row = rollup.setdefault(key, {"installed": 0, "fired": 0, "never_fired": 0,
                                  "never_fired_command_only": 0, "description_chars": 0,
                                  "all_description_chars": 0, "shadowed_by_personal": 0,
                                  "shadowed_skills": [], "other_components": [],
                                  "server_calls": server_calls_by_plugin.get(key, 0)})
    row["other_components"] = plugin_components(meta["path"])
    row["declares_mcp"] = key in plugins_declaring_mcp
    # An entry whose install path is gone is a broken install, not an unused capability — the same
    # split the project-scoped MCP rule draws between an impossible zero and an unmeasured one.
    # Nothing loads from a directory that is absent, so no skill of its could ever have fired and
    # its zero says nothing about whether the user wants it.
    row["path_exists"] = os.path.isdir(meta["path"])
    if not row["path_exists"]:
        out["unavailable"].append(
            f"{key}: install path missing ({meta['path']}) — it loads nothing, so it gets no "
            "capability verdict; the stale entry in installed_plugins.json is the finding")

for row in rollup.values():
    row["approx_tokens"] = round(row["description_chars"] / CHARS_PER_TOKEN)
    row["all_approx_tokens"] = round(row["all_description_chars"] / CHARS_PER_TOKEN)
# Ranked by the whole cost, which is what the report's plugin table sorts on.
out["rollup_by_plugin"] = dict(
    sorted(rollup.items(), key=lambda kv: -kv[1]["all_description_chars"]))

all_chars = sum(m["description_chars"] for m in skills_installed.values())
dead_chars = sum(r["description_chars"] for r in rollup.values())
out["description_cost"] = {
    "installed_skills": len(skills_installed),
    "never_fired_skills": len(skills_installed) - len(fired),
    "all_chars": all_chars,
    "never_fired_chars": dead_chars,
    "all_approx_tokens": round(all_chars / CHARS_PER_TOKEN),
    "never_fired_approx_tokens": round(dead_chars / CHARS_PER_TOKEN),
    "never_fired_pct": round(dead_chars * 100 / all_chars) if all_chars else 0,
    "chars_per_token": CHARS_PER_TOKEN,
}

json.dump(out, sys.stdout, ensure_ascii=False, indent=2)
