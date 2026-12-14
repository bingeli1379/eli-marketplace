# sdd-godot

**SDD stack pack — Godot game development.** Extends the [`sdd`](../sdd) core plugin with the
`godot-engineer` agent and Godot game development skills. Part of the spec-driven multi-agent workflow.

## What it adds

- **Agent** `sdd-godot:godot-engineer` — GDScript-first (C# capable) Godot 4.x: scenes, nodes, autoloads, signals, resources, and game systems (player controller, inventory, dialogue, save/load, HUD).
- **Skills** (32): csharp-godot, csharp-signals, gdscript-advanced, gdscript-patterns, godot-2d-essentials, godot-animation-system, godot-audio-system, godot-camera-system, godot-code-review, godot-component-system, godot-debugging, godot-dependency-injection, godot-dialogue-system, godot-event-bus, godot-export-pipeline, godot-hud-system, godot-input-handling, godot-inventory-system, godot-localization, godot-math-essentials, godot-optimization, godot-physics-system, godot-player-controller, godot-project-architecture, godot-project-setup, godot-resource-pattern, godot-save-load, godot-scene-organization, godot-state-machine, godot-testing, godot-tween-animation, godot-ui.

## Install

[Codex setup and limits](../../README.md#codex) · Claude Code instructions below.

```
/plugin install sdd-godot@eli-marketplace
```

In Claude Code this pack declares `dependencies: ["sdd"]`, so installing this pack pulls in the `sdd` core
plugin automatically. The agent eager-loads core skills (agent-guidelines,
engineering-checklist, …) cross-plugin by bare name.

## How it fits

The core orchestrator dispatches this pack's agent by its namespaced `subagent_type`
(`sdd-godot:godot-engineer`), found by its name and routed to the `(Game)` tasks its description declares — `sdd/references/agent-routing.md` › *Stack packs*. If this
pack is not installed, core falls back to a general-purpose agent and suggests
installing it. See the [`sdd` README](../sdd/README.md) for the full workflow and the
maintenance guide for adding/maintaining packs.
