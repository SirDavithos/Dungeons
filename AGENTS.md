# Project Guidance

Godot 4.7.2, GDScript-only co-op game (main scene: `scenes/Menu/MainMenu.tscn`). There is no build, test, lint, or CI tooling: verify changes by opening/running the project in the Godot editor so resources import. The `[dotnet]` section in `project.godot` is vestigial; the project has no C# code.

## Documentation to read before changing structure

- Before adding, moving, or substantially refactoring scripts or scenes, read [the project structure guide](docs/PROJECT_STRUCTURE.md). Its "Dónde va el código" table decides where a change belongs.
- For item catalogs, character customization, combat states, or campaign/event design, also read [the content architecture](docs/CONTENT_ARCHITECTURE.md).
- **`docs/CONTENT_ARCHITECTURE.md` describes the target architecture, not the current state.** Many folders and systems it lists (mods, item `.tres` catalogs, some Combat scripts) do not exist yet. Create content folders only when adding their first real resource; do not scaffold the whole target tree or add `.gitkeep` files.
- `graphify-out/GRAPH_REPORT.md` is a generated code graph; useful for architecture questions, but it can lag behind the code.

## Conventions that differ from defaults

- Global autoloads: `LocalizationManager`, `GameState`, `CharacterManager`, `AudioManager`, `MenuTheme`, `RoomManager`, `InventoryController`. Use them instead of inventing new singletons; adding or removing one requires updating `docs/PROJECT_STRUCTURE.md`.
- New UI text uses stable keys via `tr("UI_KEY")` with entries in `translations/ui.csv` (columns `en`, `es`). Never branch on language inside screens.
- The scene owns nodes, layout, and static geometry; its same-named script queries those nodes by name. Do not rebuild in GDScript a wall, platform, or spawn point that belongs in the `.tscn`.
- Keep code in its owning domain; no ownerless `Utils/` folders. When moving or renaming a script, update `preload`/`extends` references, `.tscn` references, and the structure guide in the same change.
- Do not edit Godot `.uid` files manually.
- Docs, design notes, and commit messages are written in Spanish.

## Git gotchas

- `assets/` and most of `extras/` are intentionally gitignored (only `extras/catalog/` auto-tracks there). New files placed under them will not appear in `git status`; this is expected — do not "fix" `.gitignore` or force-add them.
- `demo/` is leftover from a failed heightmap-extension test; it will be deleted. Ignore it entirely — do not edit, extend, or reference it.
