# Eli Marketplace

A personal [Claude Code](https://claude.ai/code) plugin marketplace with a [Codex installation path](#codex) for the same skills.

## Plugins

| Plugin | Description | Compatibility |
|--------|-------------|---------------|
| [dev-workflow](./plugins/dev-workflow) | Daily workflow commands — commit, release, sharpen a task, write a PR description, hand a session off | Claude Code · Codex |
| [prompt-workflow](./plugins/prompt-workflow) | The same for your prompt files — author, audit, improve from real usage, trim what a model upgrade or old edits left behind, prune what never fires | Claude Code · Codex (partial usage data) |
| [issue-tracing](./plugins/issue-tracing) | On-call triage — turn a Grafana or Kibana/ELK URL into a structured incident report | Claude Code · Codex (MCP required) |
| [code-review-workflow](./plugins/code-review-workflow) | Criteria a running reviewer loads — which changed files are worth reading how deeply, and which findings are worth reporting | Claude Code · Codex |
| [sdd](./plugins/sdd) | Spec-driven multi-agent development workflow core — propose, validate, apply, complete | Claude Code · Codex skills¹ |
| [sdd-vue](./plugins/sdd-vue) | SDD stack pack — Vue/Nuxt frontend engineer and frontend skills | Claude Code · Codex skills¹ |
| [sdd-dotnet](./plugins/sdd-dotnet) | SDD stack pack — ASP.NET / .NET backend engineer and skills | Claude Code · Codex skills¹ |
| [sdd-python](./plugins/sdd-python) | SDD stack pack — Python backend/ML engineer and skills | Claude Code · Codex skills¹ |
| [sdd-godot](./plugins/sdd-godot) | SDD stack pack — Godot game engineer and skills | Claude Code · Codex skills¹ |
| [sdd-electron](./plugins/sdd-electron) | SDD stack pack — Electron desktop engineer and skills | Claude Code · Codex skills¹ |
| [sdd-database](./plugins/sdd-database) | SDD stack pack — database engineer and datastore skills | Claude Code · Codex skills¹ |
| [sdd-devops](./plugins/sdd-devops) | SDD stack pack — DevOps engineer and infrastructure skills | Claude Code · Codex skills¹ |
| [knowledge-generator](./plugins/knowledge-generator) | Generate a project-knowledge skill and its maintainer toolkit for your own company — answer a few setup questions, an AI fills in the templates | Claude Code · Codex (symlinks) |

¹ In Claude Code, installing a stack pack also installs core and registers its specialist. See [Building your own stack pack](./plugins/sdd/README.md#building-your-own-stack-pack).

## Codex

From a local checkout, register its absolute path once. Pass the desired plugin names to the installer. It reads the Claude manifests for local dependencies, installs core before a stack pack, skips enabled plugins and stops on disabled entries.

```bash
codex plugin marketplace add "$PWD"
python3 scripts/install-codex.py dev-workflow sdd-vue
codex plugin list
```

With raw `codex plugin add`, install `sdd@eli-marketplace` separately for stack packs. Start a new session and select `$dev-workflow:sharpen` with a task. Manual skills stay out of automatic selection. Claude's `user-invocable: false` skills can still appear in the Codex picker.

### Running shared skills

Merge these instructions into your Codex guidance (for example, your user `AGENTS.md`) if your environment does not already supply them.

- For each loaded skill, resolve `${CLAUDE_SKILL_DIR}` to the directory containing its `SKILL.md` and `${CLAUDE_PLUGIN_ROOT}` to its owning plugin directory. Use absolute paths in commands. Recompute both when switching skills.
- Treat `$ARGUMENTS` as the user's instructions for that skill, excluding the invocation itself. Use available equivalents for Claude tools and load named skills from the enabled skill list. Report missing capabilities. Respect session permissions and the skill's tool limits.
- Show manual invocations as `$plugin:skill`. When delegation is allowed, keep each batch within both the workflow and session limits.

These are model instructions. Claude `allowed-tools` does not configure a Codex sandbox. Use a read-only sandbox for review and grant writes only where needed for implementation. A reviewer without report-directory access returns its findings inline. Shell variables and MCP command arguments need separate runtime support.

### Runtime limits

- **SDD** — Enable delegation. [Codex routing](plugins/sdd/references/agent-routing.md#codex-routing) resolves roles from enabled skills and tells each worker to load its own role and preloads. Passing `subagent_type` alone does not load them. In ephemeral sessions use fresh workers without a history fork. Use persistent sessions for durable transcripts. [Run timing](plugins/sdd/README.md#run-timing) accepts an explicit parent rollout.
- **prompt-workflow** — `usage-audit` separates explicit skill injections, observed skill file reads and completed MCP events in retained local Codex sessions. `trim-skills` cannot infer disuse from missing events.
- **issue-tracing** — configure Elasticsearch MCP for logs and Grafana MCP for dashboards in Codex. Grant access to the relevant source directories.
- **knowledge-generator** — follow [Codex setup for the generated kit](plugins/knowledge-generator/README.md#codex) to expose the reader and manual commands.

### Maintaining invocation policy

Set `disable-model-invocation: true` in Claude frontmatter for manual-only skills. Run `python3 scripts/sync-codex-skill-policy.py --apply` and include the generated `agents/openai.yaml` files. `scripts/check-structure.sh` checks for drift. The same check covers generated skill templates. Resolve conflicting custom metadata manually.

Run `python3 scripts/test-codex-install.py` with the Codex CLI to install the local marketplace into a temporary `CODEX_HOME` and compare the picker with the model-visible catalog. This uses no model requests. The prompt eval runner supplies its own catalog and cannot test installation.

## Claude Code

### Install

**Step 1** — open Claude Code:

```bash
claude
```

**Step 2** — add the marketplace (one-time):

```
/plugin marketplace add bingeli1379/eli-marketplace
```

**Step 3** — install a plugin by `<plugin>@<marketplace>` (the marketplace name is `eli-marketplace`):

```
/plugin install sdd@eli-marketplace
```

Repeat for any plugin listed above (e.g. `sdd-vue@eli-marketplace`, `dev-workflow@eli-marketplace`). Installing an `sdd-*` pack pulls in the `sdd` core automatically.

**Step 4** — restart Claude Code to load the plugin.

### Uninstall

```
/plugin uninstall sdd@eli-marketplace
```

## License

MIT
