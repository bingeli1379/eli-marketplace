# Agent Routing

Authoritative map from a task tag / role name to the agent that handles it.
The sdd **core** plugin owns the orchestrator, architect, the four cross-cutting
reviewers, and technical-writer — a fixed set. Every **implementation** specialist
ships as an `sdd-<stack>` pack, from this marketplace or any other; core finds
the installed ones by name and reads the task tag each declares (*Stack packs*). A pack
is never guaranteed to be installed — dispatch tolerates its absence (*Dispatch
protocol*, step 3).

This file is the single source of truth consumed by `orchestrator.md` (dispatch),
`/apply` (dispatch), `/quick` (dispatch + inline skill-borrow), `/propose` (task
tags), `/validate` (tag check), and `/role` (persona resolution).

## Core roles

| Task tag | Role name | `subagent_type` |
|---|---|---|
| — | architect | `sdd:architect` |
| `(Performance)` | performance-engineer | `sdd:performance-engineer` |
| `(E2E)` | qa-engineer | `sdd:qa-engineer` |
| `(Security)` | security-engineer | `sdd:security-engineer` |
| `(Documentation)` | technical-writer | `sdd:technical-writer` |
| — | review-engineer | `sdd:review-engineer` |

Always present; no fallback path.

## Stack packs

**Found by name.** A plugin named `sdd-<stack>` that ships `agents/<stack>-engineer.md` is a
stack pack: its role name is `<stack>` and it dispatches as `subagent_type`
`sdd-<stack>:<stack>-engineer`. `<stack>` is lowercase `[a-z0-9-]+`. Discovery never consults
a list of packs, so one built in someone else's marketplace or loaded with `--plugin-dir` takes part
exactly like one from here.

**The tag is declared, not derived.** The agent's `description` opens with the task tags it
takes, in one parenthesis, comma-separated — `(Frontend) React engineer …`, or `(Frontend, Backend)`
for a stack that spans both, such as Nuxt with its `server/api/` routes. Several packs may declare
the same tag (a Vue and a React engineer both take `(Frontend)`); a pack that declares no
tag, or a core tag, is discovered but takes no tasks, and the run says so.

**Discovery.** The installed packs are the entries of the Agent tool's available agent types
matching `sdd-<stack>:<stack>-engineer`, each with the description it ships — the tag is read
from there. Read them at the start of every run that tags or dispatches; never from a
remembered set, since installs change between sessions.

**Known tags** — a tag names the kind of software the task builds, never the technology;
which technology is the pack's business, picked at dispatch (*One tag, several packs*). These
are valid even where no pack declaring them is installed, so a spec written on one machine still
dispatches on another. The brief is the role a fallback dispatch plays (*Dispatch protocol*,
step 3):

| Tag | Covers | Packs here | Fallback brief |
|---|---|---|---|
| `(Frontend)` | a client app shipped to the browser (SPA, JS bundle) | sdd-vue | Frontend engineer: components, state, styling, build tooling, FE tests. |
| `(Backend)` | the server app: APIs, business logic, jobs — and the views it renders itself (Razor, WebForms, Jinja) | sdd-dotnet, sdd-python, sdd-vue (Nuxt `server/api/`) | Backend engineer: APIs, business logic, data access, domain models, server-rendered views. |
| `(Desktop)` | an installed desktop application | sdd-electron | Desktop app engineer: main/renderer processes, IPC, native OS integration, packaging. |
| `(Game)` | a game: scenes, game loop, input, physics | sdd-godot | Game engineer: scenes, game loop, input, physics, game data and save systems. |
| `(Database)` | schema, migrations, queries, stored procedures | sdd-database | Database specialist: schema design, migration strategy, query/index optimization, data integrity. |
| `(DevOps)` | build, deploy and infrastructure config | sdd-devops | DevOps engineer: Docker, Kubernetes, CI/CD, infra config, monitoring. |

A tag only an installed third-party pack declares is valid too.

**One tag, several packs.** Whoever dispatches picks, at that moment and once per task group,
the pack whose description best fits the code the group touches — read against the repo itself (its manifests, dependencies,
file types). Nobody is asked and nothing is recorded: the installed packs change, so the pick is
made fresh on every run. Whenever more than one pack declared the tag, the pick is shown:
`/quick` in its plan's *Agents to Dispatch*, `/apply` in its final report's *派工對象*.

## Dispatch protocol (orchestrator, `/quick`, `/apply`)

1. **Resolve** the tag: a core tag through *Core roles*; any other to the installed pack
   declaring it (*Stack packs*, and *One tag, several packs* when more than one does), or,
   when none is installed, to the fallback in step 3.
2. **Dispatch** with the Agent tool using that `subagent_type`. When the pack is
   installed, the harness loads the agent's full definition (system prompt +
   eager `skills:`) automatically — do **not** read or embed the agent file.
3. **Fallback (pack absent)** — no installed pack declares the tag, or the dispatch returns
   `Agent type '…' not found` (the pack went away mid-run). Then:
   - Dispatch `general-purpose` instead, with the tag's brief from *Known tags* as its role
     (a tag missing there: `Engineer for <tag>`) plus the same task prompt.
   - **`general-purpose` has no `skills:` frontmatter, so it auto-loads nothing.**
     Instruct the fallback dispatch to load `agent-guidelines` **first and
     unconditionally** via the Skill tool — a real pack agent gets it eagerly, and it
     carries the Implementation Protocol, the Completion Contract, and the
     `NEEDS`/`CONFLICT`/`BLOCKED` vocabulary the orchestrator relies on. Without it the
     fallback agent silently loses the whole worker protocol.
   - The pack's stack skills do **not** exist either, so beyond that the fallback agent
     loads only **core** universal skills on demand (`engineering-checklist`,
     `test-driven-development`, `clean-architecture`, etc.) — never a pack's
     skill.
   - **Tell the user, loudly:** e.g. `⚠️ 沒有已安裝的 pack 接 (Frontend)，改用通用 agent 執行（無專屬 skill，品質下降）。建議安裝 sdd-vue。` This notice is per-run and live — never cached.
4. **Every pack dispatch tells the agent to load `agent-guidelines` unless it is already in
   its context.** A pack written outside this marketplace may not preload it, and the Agent
   tool's list shows a pack's description, never its `skills:` — so the dispatch cannot tell
   which packs need it, and the instruction costs a pack that has it nothing.

## Agent-file resolution (`/role` persona, `/quick` inline skill-borrow)

These two flows read an agent's markdown directly (for the full persona, or to
borrow its `skills:` list). Resolve the file by where the role lives:

- **core role** → `${CLAUDE_PLUGIN_ROOT}/agents/<role>.md`
- **stack pack** → `<pack>` is `sdd-<stack>`, `<role>` is `<stack>-engineer`, and the file lives in that plugin. Resolve it from the harness's install
  record, `<config>/plugins/installed_plugins.json` (`{"plugins": {"<plugin>@<marketplace>":
  [{"installPath": …, "version": …}]}}`): take the `<pack>@…` key — the one from the
  marketplace `sdd@…` is installed from, when more than one exists — and read
  `<installPath>/agents/<role>.md`:
```bash
python3 - "<pack>" "<role>" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}" <<'PY'
import json, os, sys
pack, role, cfg = sys.argv[1:4]
try:
    plugins = json.load(open(os.path.join(cfg, "plugins", "installed_plugins.json")))["plugins"]
    if not isinstance(plugins, dict):
        raise TypeError("plugins is not an object")
    core = next((k.split("@", 1)[1] for k in plugins if k.startswith("sdd@")), None)
    keys = [k for k in plugins if k.startswith(pack + "@")]
    key = pack + "@" + core if pack + "@" + str(core) in keys else (keys or [None])[0]
    for entry in plugins.get(key) or []:
        path = os.path.join(entry["installPath"], "agents", role + ".md")
        if os.path.isfile(path):
            print(path)
            break
except Exception as e:
    print(f"cannot resolve: {e!r}", file=sys.stderr)
    sys.exit(2)
PY
```
  (e.g. `<pack>=sdd-vue`, `<role>=vue-engineer`). The block stays flush-left: an
  indented `PY` does not close the heredoc. Empty output with exit 0 means not installed.
  A non-zero exit — `python3` missing, or the install record unreadable or malformed
  (`cannot resolve: …` on stderr) — is not "not installed": say the lookup could not run
  and treat the pack as unresolved, with the same consequences below. Never resolve it by scanning
  `plugins/cache/` or `plugins/marketplaces/`: a cache directory can outlive an
  uninstall, a same-named pack from another marketplace can sit beside it, and the
  marketplace clone exists whether or not the pack is installed. No entry, or no file at
  its `installPath` → the pack is not installed, unless the Agent tool still lists
  `<pack>:<role>`: then it was loaded with `--plugin-dir`, which writes no install record,
  and the file is unresolved rather than absent — say that instead of the message below.
  - `/role` → tell the user `該 specialist 屬於 <pack>，尚未安裝。請先安裝 <pack> 再 /sdd:role。` and stop.
  - `/quick` inline → skip borrowing pack skills; load only core skills and note the degradation (same spirit as the dispatch fallback).
