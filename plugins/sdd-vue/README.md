# sdd-vue

**SDD stack pack — Vue / Nuxt frontend.** Extends the [`sdd`](../sdd) core plugin with the
`vue-engineer` agent and Vue / Nuxt frontend skills. Part of the spec-driven multi-agent workflow.

## What it adds

- **Agent** `sdd-vue:vue-engineer` — Vue ecosystem (Nuxt SSR, Vue 3 Vite SPA, legacy Vue 2, single-spa): components, pages, composables, Pinia stores, styling, build tooling, and frontend testing.
- **Skills** (29): accessibility, antfu, core-web-vitals, create-adaptable-composable, frontend-testing-best-practices, nuxt, pinia, pixi-js, pnpm, tailwind-best-practices, tailwindcss, threejs-geometry, threejs-tresjs, turborepo, typescript-advanced-types, unocss, vite, vitepress, vitest, vue, vue-best-practices, vue-debug-guides, vue-jsx-best-practices, vue-options-api-best-practices, vue-pinia-best-practices, vue-router-best-practices, vue-testing-best-practices, vueuse-functions, web-design-guidelines.

## Install

[Codex setup and limits](../../README.md#codex) · Claude Code instructions below.

```
/plugin install sdd-vue@eli-marketplace
```

In Claude Code this pack declares `dependencies: ["sdd"]`, so installing this pack pulls in the `sdd` core
plugin automatically. The agent eager-loads core skills (agent-guidelines,
engineering-checklist, …) cross-plugin by bare name.

## How it fits

The core orchestrator dispatches this pack's agent by its namespaced `subagent_type`
(`sdd-vue:vue-engineer`), found by its name and routed to the `(Frontend)` and `(Backend)` tasks its description declares (Backend: Nuxt `server/api/`) — `sdd/references/agent-routing.md` › *Stack packs*. If this
pack is not installed, core falls back to a general-purpose agent and suggests
installing it. See the [`sdd` README](../sdd/README.md) for the full workflow and the
maintenance guide for adding/maintaining packs.
