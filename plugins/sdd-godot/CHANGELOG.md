# Changelog

## [1.1.1] - 2026-12-07

### Fixed
- Godot work now loads the matching skill even when the API looks familiar. Without it, answers often followed an older engine release (input device IDs, audio defaults, typed overrides, packed-array setters, signal build errors, debugger and tween features). This applies to direct questions and to the Godot engineer agent alike.
- GDScript questions about property setters, `@tool` scripts and metaprogramming now reach the advanced GDScript skill instead of the general one.
- Skills no longer describe themselves as Godot 4.3+ only.

## [1.1.0] - 2026-12-04

### Added
- New Godot projects get a complete default architecture: feature folders with their own art, one owner per piece of saved game state, a main scene that keeps the HUD alive across map changes, editor-built tile sets and animations, a single versioned save file with backups, unit and acceptance tests running in CI, and lint from the first commit. Rules that only fit some games, like y-sorting or pixel-art scaling, apply only to those games.

### Changed
- The Godot engineer takes `(Game)` tasks and is found by sdd from its name.
- The Godot engineer sorts top-down 2D scenes by depth with y-sort instead of hand-tuned draw order.
- The Godot engineer runs the formatter and linter only in projects configured for them, instead of pointing at an export guide that never covered linting.

### Fixed
- Input-driven Godot tests now run with a display, so they actually work instead of failing under headless mode.

## [1.0.7] - 2026-12-03

### Changed
- Godot skills are updated to their latest upstream guidance, with new references on animation, UI layout, localization, export and release planning, and typed signals.

## [1.0.6] - 2026-11-15

### Changed
- The pack's skills no longer appear in the slash-command picker, matching the other packs. The agent still loads them when a task needs them.

## [1.0.5] - 2026-09-14

### Changed
- The agent no longer carries textbook code samples. They pulled it toward copying a typical shape instead of the one your repo already uses, which is the opposite of what it is told to do. It keeps what only it can supply: the signals that identify your stack, which skill to load for which job, and any place it overrides a bundled best-practice skill.
- It also keeps its five detection signals, including the one that stops it promising a web export from a C# project.

## [1.0.4] - 2026-08-24

### Changed
- Shorter name in the Codex plugin list — "SDD Godot" instead of "SDD — Godot Pack", matching the rest of the SDD family.

## [1.0.3] - 2026-08-04

### Changed
- The pack carries a name in the plugin list and is described as a stack pack, so the sdd family reads as one set rather than separate entries.

## [1.0.2] - 2026-07-25

### Changed
- Refreshed the bundled Godot skills from upstream. The physics and UI guidance was substantially rewritten, and new reference material was added on collision layers, physics interpolation, Jolt differences, raycasting, physics troubleshooting, and UI patterns.

## [1.0.1] - 2026-06-24

### Changed
- The Godot engineer reasons more deeply (higher reasoning effort) for more thorough implementation and review.

## [1.0.0] - 2026-06-19

### Added
- Initial release. Bundles the Godot game engineer and its Godot game skills, extracted from the sdd core plugin. Install alongside sdd (pulled in automatically as a dependency) to add Godot game support to the spec-driven workflow.
