# sdd-electron

**SDD stack pack — Electron desktop.** Extends the [`sdd`](../sdd) core plugin with the
`electron-engineer` agent and Electron desktop skills. Part of the spec-driven multi-agent workflow.

## What it adds

- **Agent** `sdd-electron:electron-engineer` — Electron main/preload, IPC, native OS integration, window management, auto-update, packaging; strict contextIsolation/sandbox.
- **Skills** (2): electron, electron-dev. Canvas / WebGL rendering in the renderer (PixiJS, Three.js, TresJS) ships with [`sdd-vue`](../sdd-vue), whose agent owns the renderer.

## Install

[Codex setup and limits](../../README.md#codex) · Claude Code instructions below.

```
/plugin install sdd-electron@eli-marketplace
```

In Claude Code this pack declares `dependencies: ["sdd"]`, so installing this pack pulls in the `sdd` core
plugin automatically. The agent eager-loads core skills (agent-guidelines,
engineering-checklist, …) cross-plugin by bare name.

## How it fits

The core orchestrator dispatches this pack's agent by its namespaced `subagent_type`
(`sdd-electron:electron-engineer`), found by its name and routed to the `(Desktop)` tasks its description declares — `sdd/references/agent-routing.md` › *Stack packs*. If this
pack is not installed, core falls back to a general-purpose agent and suggests
installing it. See the [`sdd` README](../sdd/README.md) for the full workflow and the
maintenance guide for adding/maintaining packs.
