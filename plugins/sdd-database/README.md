# sdd-database

**SDD stack pack — Database.** Extends the [`sdd`](../sdd) core plugin with the
`database-engineer` agent and Database skills. Part of the spec-driven multi-agent workflow.

## What it adds

- **Agent** `sdd-database:database-engineer` — schema design, migration strategy, query/index optimization, and data integrity across SQL Server, PostgreSQL, MongoDB, and analytics stores.
- **Skills** (8): database-schema-design, mongodb-query-optimizer, mongodb-schema-design, postgres-pro, sql-expert, sql-optimization, sql-query-optimization, sqlserver-diagnostics.

## Install

[Codex setup and limits](../../README.md#codex) · Claude Code instructions below.

```
/plugin install sdd-database@eli-marketplace
```

In Claude Code this pack declares `dependencies: ["sdd"]`, so installing this pack pulls in the `sdd` core
plugin automatically. The agent eager-loads core skills (agent-guidelines,
engineering-checklist, …) cross-plugin by bare name.

## How it fits

The core orchestrator dispatches this pack's agent by its namespaced `subagent_type`
(`sdd-database:database-engineer`), found by its name and routed to the `(Database)` tasks its description declares — `sdd/references/agent-routing.md` › *Stack packs*. If this
pack is not installed, core falls back to a general-purpose agent and suggests
installing it. See the [`sdd` README](../sdd/README.md) for the full workflow and the
maintenance guide for adding/maintaining packs.
