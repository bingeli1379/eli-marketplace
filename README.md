# Eli Marketplace

A personal [Claude Code](https://claude.ai/code) plugin marketplace hosting custom skills and commands.

## Plugins

| Plugin | Description | Compatibility |
|--------|-------------|---------------|
| [dev-workflow](./plugins/dev-workflow) | Daily workflow commands — commit, release, sharpen a task, write a PR description, hand a session off | Claude Code · Codex |
| [prompt-workflow](./plugins/prompt-workflow) | The same for your prompt files — author, audit, improve from real usage, trim what a model upgrade or old edits left behind, prune what never fires | Claude Code · Codex |
| [issue-tracing](./plugins/issue-tracing) | On-call triage — turn a Grafana or Kibana/ELK URL into a structured incident report | Claude Code · Codex |
| [code-review-workflow](./plugins/code-review-workflow) | Criteria a running reviewer loads — which changed files are worth reading how deeply, and which findings are worth reporting | Claude Code · Codex |
| [sdd](./plugins/sdd) | Spec-driven multi-agent development workflow core — propose, validate, apply, complete | Claude Code (Codex: degraded) |
| [sdd-vue](./plugins/sdd-vue) | SDD stack pack — Vue/Nuxt frontend engineer and frontend skills | Claude Code (Codex: degraded) |
| [sdd-dotnet](./plugins/sdd-dotnet) | SDD stack pack — ASP.NET / .NET backend engineer and skills | Claude Code (Codex: degraded) |
| [sdd-python](./plugins/sdd-python) | SDD stack pack — Python backend/ML engineer and skills | Claude Code (Codex: degraded) |
| [sdd-godot](./plugins/sdd-godot) | SDD stack pack — Godot game engineer and skills | Claude Code (Codex: degraded) |
| [sdd-electron](./plugins/sdd-electron) | SDD stack pack — Electron desktop engineer and skills | Claude Code (Codex: degraded) |
| [sdd-database](./plugins/sdd-database) | SDD stack pack — database engineer and datastore skills | Claude Code (Codex: degraded) |
| [sdd-devops](./plugins/sdd-devops) | SDD stack pack — DevOps engineer and infrastructure skills | Claude Code (Codex: degraded) |
| [knowledge-generator](./plugins/knowledge-generator) | Generate a project-knowledge skill and its maintainer toolkit for your own company — answer a few setup questions, an AI fills in the templates | Claude Code · Codex |

The `sdd-*` stack packs each declare `dependencies: ["sdd"]`, so installing a pack pulls in the `sdd` core automatically. sdd finds any installed `sdd-<stack>` pack by its name, so you can build your own (an `sdd-go`, say) in your own marketplace — see [Building your own stack pack](./plugins/sdd/README.md#building-your-own-stack-pack).

**Compatibility legend**

- **Claude Code · Codex** — fully portable. Claude-specific frontmatter (`allowed-tools`, `$ARGUMENTS`) is silently ignored or gracefully degraded on Codex; behavior is otherwise identical.
- **Claude Code (Codex: degraded)** — built around Claude Code subagent dispatch (`agents/*.md` + `subagent_type`), which Codex does not support. The skills still load on Codex but run inline in the main agent without the specialized parallel agent orchestration.

## Install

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

## Uninstall

```
/plugin uninstall sdd@eli-marketplace
```

## License

MIT
