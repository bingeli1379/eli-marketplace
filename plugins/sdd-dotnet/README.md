# sdd-dotnet

**SDD stack pack — ASP.NET / .NET backend.** Extends the [`sdd`](../sdd) core plugin with the
`dotnet-engineer` agent and ASP.NET / .NET backend skills. Part of the spec-driven multi-agent workflow.

## What it adds

- **Agent** `sdd-dotnet:dotnet-engineer` — ASP.NET across modern .NET Core and legacy .NET Framework: API endpoints, business logic, EF Core/Dapper, domain models, following Clean/Layered Architecture.
- **Skills** (12): analyzing-dotnet-performance, authentication, caching, dotnet-best-practices, dotnet-grpc, dotnet-nunit, dotnet-upgrade, ef-core, error-handling, legacy-aspnet, minimal-api, resilience.

## Install

[Codex setup and limits](../../README.md#codex) · Claude Code instructions below.

```
/plugin install sdd-dotnet@eli-marketplace
```

In Claude Code this pack declares `dependencies: ["sdd"]`, so installing this pack pulls in the `sdd` core
plugin automatically. The agent eager-loads core skills (agent-guidelines,
engineering-checklist, …) cross-plugin by bare name.

## How it fits

The core orchestrator dispatches this pack's agent by its namespaced `subagent_type`
(`sdd-dotnet:dotnet-engineer`), found by its name and routed to the `(Backend)` tasks its description declares — `sdd/references/agent-routing.md` › *Stack packs*. If this
pack is not installed, core falls back to a general-purpose agent and suggests
installing it. See the [`sdd` README](../sdd/README.md) for the full workflow and the
maintenance guide for adding/maintaining packs.
