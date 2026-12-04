---
name: godot-project-architecture
description: "Use when starting a new Godot 4 game project or making a project-wide architecture call in one — folder layout, where a new feature's scene/script/data goes, which state becomes an autoload, how maps switch while the HUD persists, data-driven content, the art-asset pipeline, the save file, unit vs acceptance tests, lint and CI. Phrasings: new Godot project, project structure, lay out the project, where does this go, should this be an autoload, 開新 Godot 專案、專案架構、資料夾怎麼分、新功能放哪、要不要做成 autoload、換地圖 HUD 怎麼辦、存檔怎麼設計、測試跟 CI 怎麼配. NOT project settings / .gitignore / input-map scaffolding (godot-project-setup), NOT the node tree inside one scene (godot-scene-organization)."
---

# Godot Project Architecture

The default architecture for a new Godot 4 project, and the answer to a project-wide decision the repo has no precedent for. An existing repo keeps its own layout and conventions — `godot-engineer` → *Stack Detection* decides that first. For a new project this replaces `godot-project-setup`'s split-layout (`scenes/ scripts/`) default; that skill still owns project settings, `.gitignore` / `.gitattributes` and the input map.

Grounded in the official best-practice pages — <https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html>, <https://docs.godotengine.org/en/stable/tutorials/best_practices/autoloads_versus_regular_nodes.html> — and <https://github.com/abmarnie/godot-architecture-organization-advice>; where those change, they win over this file.

Sections 1, 2 and 4–7 hold for any game. A section 3 rule that depends on the game's shape — several maps, top-down 2D, pixel art, tile maps — names that shape, and a game without it skips the rule.

## 1. Folder layout — by feature

```
project.godot
Makefile                  # every command has one entry point (section 7)
core/                     # cross-feature autoloads and shared helpers only
features/<feature>/       # one gameplay domain, self-contained
  <feature>.tscn + .gd    # scenes beside their scripts
  <feature>.png / .ogg    # art and audio only this feature uses
  <feature>_state.gd      # the feature's autoload, when it owns persistent state
  <thing>_data.gd         # Resource class for its content
  <thing>_db.gd           # static loader + cache over data/
  data/<things>/*.tres    # one content entry per file
ui/                       # HUD and widgets used by more than one feature
maps/                     # level scenes; sandbox.tscn is the test map
assets/                   # game-ready art and audio used by several features (tilesets, fonts, shared sfx)
tools/                    # asset build script, other dev scripts
test/unit/<feature>/      # mirrors features/
test/acceptance/<feature>/
addons/                   # third-party plugins and code (gdUnit4, …) with their licenses, committed
```

- A feature folder holds what only that feature uses, art included — the official guidance groups assets as close to the scenes that use them as possible. Code a second feature needs moves to `core/`, a widget to `ui/`, art to `assets/` — at that point, not in advance.
- Files and folders `snake_case` (C# scripts PascalCase), `class_name` and node names PascalCase — export targets are case-sensitive where the editor's filesystem may not be.
- Raw downloaded or purchased asset packs stay out of plain git: outside the repo or under Git LFS, never edited, never loaded at runtime, each with its license file. `tools/` holds a re-runnable script that cuts them into the feature folders and `assets/`. Observed: 160MB+ of raw packs committed in plain git that the game never loaded.
- Commit `*.uid` (Godot 4.4+) and `*.import` so resource references stay stable on clone; ignore `.godot/`. A file moved or renamed outside the editor moves together with its `.uid` and `.import` sidecars, or every scene referencing it breaks.
- `test/` and test-only addons are excluded from export with the export preset's exclude filter (e.g. `test/*`); the default filter ships them.

## 2. Autoloads — one owner per persistent state

- An autoload exists when state must outlive a map switch or is read by several features: one `<feature>_state.gd` per domain that has persistent state, the clock, the map router, the save manager. Stateless helpers are `class_name` + `static func` on `RefCounted`, and data shared without a lifecycle is a `static var` (4.1+) — neither is an autoload.
- State or resources one scene owns stay in that scene. The official counter-example is a global audio-player pool: global state, untraceable global access, and a pool sized wrong for every scene. Each scene keeps its own `AudioStreamPlayer`s.
- A state autoload owns its data and emits a signal on every change; maps and UI listen to it and change it only through its methods.
- Every state autoload exposes `reset()`, `export_state() -> Dictionary` and `import_state(data: Dictionary)`, and never opens a file itself (section 5).
- Scene nodes are views of that state — a crop node draws what the farm state says — so freeing a map loses nothing and needs no stash.
- Autoloads run `_ready` in their `project.godot` order; list a dependency before its dependents.

## 3. Scenes, maps and the persistent shell

- More than one map or level: the main scene is a `main.tscn` shell: a `World` node holding the current map, a `CanvasLayer` HUD, and the transition overlay. A map switch swaps `World`'s child, so the HUD is built once. In-game map switches never use `change_scene_to_file`: it frees the whole tree, HUD included, and the HUD ends up copied into every map. Observed: one HUD copy per map.
- More than one map, continued: a router autoload does the swap and carries a pending spawn name — a `Marker2D` name in the target map — never raw coordinates, since maps share no coordinate space.
- Maps are authored in the editor: tile layers painted, NPCs and objects placed as instanced scenes, each configured by an exported `Resource`. A map script wires only what the editor cannot express. Observed: a 1,500-line map script placing every NPC and HUD widget in code.
- Tile maps and sprite animation: `TileSet` and `SpriteFrames` are `.tres` resources — terrain sets for autotiling, custom data layers for per-tile gameplay flags (tillable, walkable). A build script may generate them; the game never assembles them at runtime. Observed: TileSets built in `_ready`, so the editor showed every map empty.
- Top-down 2D: depth is `y_sort_enabled` on the node holding entities, with each entity's origin at its feet; standing tiles (trees, fences, walls) go on a y-sorted `TileMapLayer`, ground layers stay unsorted beneath. Never hand-tuned `z_index`.
- New features land in `maps/sandbox.tscn` first and move into real maps once their acceptance tests pass. The main scene stays the shell; the sandbox runs through `make sandbox`.
- Pixel art: `rendering/textures/canvas_textures/default_texture_filter` = Nearest, `display/window/stretch/mode` = `viewport` with `display/window/stretch/scale_mode` = `integer` (4.2+), `physics/common/physics_interpolation` on (2D since 4.3).

## 4. Data-driven content

- Each content kind is a `Resource` class with `@export` fields, one `.tres` per entry in its feature's `data/`. Code refers to an entry by `id: StringName`.
- Gameplay numbers (prices, growth days, drop rates) live in the data, never in scripts.
- A `<thing>_db.gd` static class loads the folder once and caches by id. List it with `ResourceLoader.list_directory` (4.4+), which keeps working in an exported build where `DirAccess` sees `.remap` files instead of `.tres`.

## 5. Persistence — one save file, one writer

- A `SaveManager` autoload owns the file: it collects every state autoload's `export_state()` into one dictionary under a `version` key, writes JSON to `user://`, and on load hands each part to `import_state()`. Never a `.tres` / `.res` save: loading a resource can run a script embedded in it, and a save file is user-editable input.
- The previous save is copied to a backup before each overwrite, so a crash mid-write leaves a loadable file.
- Every `version` bump ships a migration from the previous version; dropping an old save is never the fallback. Observed: a version mismatch silently discarded the player's save.
- The save path is a variable tests override, so no test touches a real save.
- Settings (volume, key bindings) are a separate `ConfigFile` — `godot-save-load`.

## 6. Tests — two layers, one framework, both in CI

| layer | covers | location | runs |
|---|---|---|---|
| unit | state autoloads, data dbs, pure logic | `test/unit/<feature>/` | gdUnit4, headless |
| acceptance | one spec scenario per test: load the sandbox through gdUnit4's scene runner, simulate input actions, assert state and nodes | `test/acceptance/<feature>/` | gdUnit4 with a display — input simulation does not run headless; `xvfb-run` in CI |

- Each test calls `reset()` on every autoload it touches in `before_test`, so tests are independent and run in any order. Observed: a hand-written sequential runner sharing one state, where one failure cascaded and, needing a window, it was left out of CI.
- A screenshot for human review is an optional helper inside an acceptance test, written to a gitignored folder.
- Runner commands and headless flags: `godot-testing`. The scene-runner API (input simulation, frame waits): gdUnit4's docs, <https://github.com/godot-gdunit-labs/gdUnit4>.

## 7. Tooling from the first commit

- `Makefile`, Godot path overridable (`GODOT ?= <path>`): `setup` (`--headless --import`), `run`, `sandbox`, `edit`, `test`, `acceptance`, `lint`, `assets`.
- gdtoolkit: `gdformat --check` and `gdlint` over every code folder, `.gdlintrc` with default rules on — `class-definitions-order` included. A rule turned on later means re-sorting every file. Observed: that rule disabled as debt after 60+ violations. Source: <https://github.com/Scony/godot-gdscript-toolkit>.
- CI on every push and PR: import → lint → unit → acceptance under `xvfb-run`, Godot pinned to the version in `project.godot`'s `config/features`.
- The project's `CLAUDE.md` carries the commands, this layout, and the game's own hard rules.
