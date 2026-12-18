# Changelog

## [1.2.2] - 2026-12-18

### Fixed
- The Tailwind CSS skill now ships its utility-pattern, component-library and configuration guides. Its links to them previously pointed at files that were never included.

## [1.2.1] - 2026-12-07

### Fixed
- Vitest questions now load the bundled Vitest docs even when the answer seems familiar, so you get the current major's defaults, reporter output and benchmark API instead of an older version's from memory.
- Questions about where test files go, which E2E selectors to prefer, or when a heavily mocked test should become an E2E test now load the frontend testing conventions instead of getting generic testing advice.

## [1.2.0] - 2026-12-04

### Changed
- The Vue engineer takes both `(Frontend)` tasks and `(Backend)` tasks for Nuxt `server/api/` routes, and is found by sdd from its name.

## [1.1.3] - 2026-12-03

### Fixed
- The Core Web Vitals skill loads the performance skill by name instead of following a link that does not resolve between plugins.

### Changed
- Vue, Nuxt, Vite, VitePress, Vitest, Pinia, pnpm, UnoCSS and VueUse skills are updated to their latest upstream guidance.
- The Turborepo skill now comes from Vercel and reads the documentation bundled with your installed `turbo` (2.11.5 and later), so it always matches your version. On older versions the agent looks the docs up instead.

## [1.1.2] - 2026-11-15

### Added
- `pixi-js`, `threejs-geometry` and `threejs-tresjs`, moved in from `sdd-electron`. They load when `package.json` has `pixi.js`, `three` or `@tresjs/core`, in a web app or an Electron renderer.

### Fixed
- The agent now loads the Nuxt, Vitest, Pinia, router, debugging and other pack skills when the repo or task calls for them. Before, only the styling skills were ever loaded.
- When the repo has no precedent, Atomic Design wins over the feature-folder layout an upstream skill suggests.

## [1.1.1] - 2026-09-14

### Changed
- The agent no longer carries textbook code samples. They pulled it toward copying a typical shape instead of the one your repo already uses, which is the opposite of what it is told to do. It keeps what only it can supply: the signals that identify your stack, which skill to load for which job, and any place it overrides a bundled best-practice skill.

## [1.1.0] - 2026-08-22

### Added
- VitePress guidance for documentation sites — config, theme and layout, Markdown extensions, i18n, server-side rendering and the build.
- Turborepo guidance for monorepos — `turbo.json` task pipelines, local and remote caching, filtered and affected-only runs, boundaries, and how to lay packages out.
- Options API guidance for Vue written with `data()`, `methods` and `computed`, for codebases that cannot move to the Composition API. The existing Vue guidance stays Composition-API-first, so each now loads for the style you are actually writing.

## [1.0.4] - 2026-08-04

### Fixed
- The router and VueUse guidance described what it covers instead of when it applies, so it competed with its neighbours for the same request. It now states the situation that should reach it, which is what decides whether the right one loads.

### Changed
- The pack carries a name in the plugin list and is described as a stack pack, so the sdd family reads as one set rather than separate entries.

## [1.0.3] - 2026-07-25

### Fixed
- The Tailwind review guidance was written for another project's codebase: it told the assistant to import components from a package that does not exist outside that repo and to respect design tokens in files you do not have. It now inspects your own project first — your Tailwind version, your tokens, your component folder — and reports against those.
- Styling skills are now actually reachable. Nothing previously pointed the frontend or review assistant at them, so they never loaded; they now load when your repo has the matching toolchain (Tailwind or UnoCSS) and the work touches styles.

### Added
- Tailwind reviews now catch v3-era classes left in a v4 project, including the silent case: `shadow-sm` still works in v4 but means one step heavier than it used to, so nothing errors and the design is subtly off.

## [1.0.2] - 2026-06-24

### Changed
- The Vue/Nuxt engineer reasons more deeply (higher reasoning effort) for more thorough implementation and review.

## [1.0.1] - 2026-06-22

### Changed
- Sharpened when each Vue skill activates (API reference vs. best-practice standards vs. component testing), reducing overlap so the most relevant guidance loads.

## [1.0.0] - 2026-06-19

### Added
- Initial release. Bundles the Vue/Nuxt frontend engineer and its Vue/Nuxt frontend skills, extracted from the sdd core plugin. Install alongside sdd (pulled in automatically as a dependency) to add Vue/Nuxt frontend support to the spec-driven workflow.
