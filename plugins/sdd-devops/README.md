# sdd-devops

**SDD stack pack — DevOps / infrastructure.** Extends the [`sdd`](../sdd) core plugin with the
`devops-engineer` agent and DevOps / infrastructure skills. Part of the spec-driven multi-agent workflow.

## What it adds

- **Agent** `sdd-devops:devops-engineer` — Docker containerization, Kubernetes deployment, CI/CD pipelines (GitLab CI / GitHub Actions), infrastructure config, and monitoring.
- **Skills** (10): ci-cd, devops-engineer, docker, gitlab-ci-patterns, gitlab-glab, gke-reliability, gke-workload-scaling, gke-workload-troubleshooting, kubernetes-architect, kubernetes-specialist.

## Install

[Codex setup and limits](../../README.md#codex) · Claude Code instructions below.

```
/plugin install sdd-devops@eli-marketplace
```

In Claude Code this pack declares `dependencies: ["sdd"]`, so installing this pack pulls in the `sdd` core
plugin automatically. The agent eager-loads core skills (agent-guidelines,
engineering-checklist, …) cross-plugin by bare name.

## How it fits

The core orchestrator dispatches this pack's agent by its namespaced `subagent_type`
(`sdd-devops:devops-engineer`), found by its name and routed to the `(DevOps)` tasks its description declares — `sdd/references/agent-routing.md` › *Stack packs*. If this
pack is not installed, core falls back to a general-purpose agent and suggests
installing it. See the [`sdd` README](../sdd/README.md) for the full workflow and the
maintenance guide for adding/maintaining packs.
