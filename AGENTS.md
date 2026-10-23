# Project Guidance

Godot 4.7.2, GDScript-only 3D co-op game. There is no build, test, lint, or CI tooling: the only real verification is loading the project in Godot. The editor binary is recorded in `.vscode/settings.json` as `godotTools.editorPath.godot4`. The `[dotnet]` section in `project.godot` and the Mono editor build are leftovers; there is no C# code.

## Verifying changes (headless)

Using the editor binary from `.vscode/settings.json`:

- Boot/parse the project: `--headless --path . --quit`. This loads autoloads and the main scene, `scenes/Menu/MainMenu.tscn` (referenced by UID in `project.godot`).
- Parse one script quickly: `--headless --path . --check-only --script res://scripts/Gameplay/Game.gd`.
- Regenerate imports after editing `translations/ui.csv`, fonts, textures, or `.svg`: `--headless --path . --import`.
- Shutdown may print `ObjectDB instances were leaked` / `resources still in use`; that is existing noise, not a failure caused by your change.
- Headless checks cannot validate UI layout or gameplay; a human still has to run the scene in the editor for that.

## Mapa del proyecto (Graphify)

El proyecto usa el fork de Graphify para Godot instalado en `C:\Users\Davithos\graphify-godot` (parser de GDScript, `.tscn` y `.tres`). Es una instalación de Windows: en un entorno Linux sin ese binario en `PATH`, no se puede regenerar; hacerlo en la máquina Windows cuando toque.

- Salidas generadas en `graphify-out/`: `graph.json` (datos), `graph.html` (mapa navegable), `GRAPH_REPORT.md` (auditoría) y `cache/`. No las edites a mano; pueden ir por detrás del código.
- `.graphifyignore` excluye `.godot/`, `*.uid`, `*.translation`, `addons/`, `demo/`, binarios de `assets/`, `extras/music/` y `Fundamentos.txt`. Si añades una carpeta pesada o generada, ignórala ahí antes de regenerar.
- Consultar sin reconstruir: `graphify query "..."`, `graphify path "Game.gd" "MissionFlow.gd"`, `graphify explain "GameEnemySystem"`.
- Regenerar solo con cambios significativos de código/arquitectura (nuevos scripts o escenas, módulos movidos/renombrados, dependencias nuevas). Los cambios de documentación, textos, estilos o correcciones menores no lo requieren.
- `graphify update .` solo re-extrae código (sin LLM) y conserva las etiquetas de comunidad por pertenencia de nodos; los cambios en docs, papers o imágenes siguen necesitando el flujo completo del skill.

## Source of truth

- `docs/DEVELOPMENT_ROADMAP.md` tracks implemented vs pending work and the current design direction. `Fundamentos.txt` is historical conversation, not a spec; the roadmap and explicit user decisions win conflicts.
- `docs/PROJECT_STRUCTURE.md` (ownership table) and `docs/CONTENT_ARCHITECTURE.md` (target content layout) describe some modules that do not exist yet, e.g. `scripts/Gameplay/Director/`, `scripts/Gameplay/Combat/`, `LevelEventDefinition.gd`, `CampaignTwistDefinition.gd`, `scripts/Systems/Mods/`, `scenes/Settings/ModsManager.tscn`. Check the filesystem before preloading or importing anything from them.
- The content scaffold (`resources/items/`, `resources/characters/`, `scenes/Items/`) exists but is empty. Create folders only with their first real resource; do not add `.gitkeep` files.

## Documentación

Actualizar la documentación es parte de la tarea, no un extra opcional:

- Al cerrar una tarea, marcarla `[x]`/`[~]` en `docs/DEVELOPMENT_ROADMAP.md` con una evidencia breve (escena, sistema o prueba). Si cambió una decisión, editar primero "Dirección vigente" y la tabla de conflictos de ese mismo archivo.
- Al abrir trabajo nuevo, añadirlo a "Próximas tareas" (o a la fase que desbloquee) antes de implementarlo.
- Si el cambio añade, mueve o renombra scripts, escenas, recursos, autoloads o carpetas, actualizar `docs/PROJECT_STRUCTURE.md` en el mismo cambio.
- Si toca contenido, datos o textos visibles, actualizar `docs/CONTENT_ARCHITECTURE.md` y `translations/ui.csv`, y regenerar con `--import`.
- Si cambia un flujo de trabajo, comando o verificación, actualizar `AGENTS.md` y, si aplica, `README.md`.
- Si el cambio altera de forma significativa dependencias o arquitectura (nuevos scripts/escenas, módulos movidos o renombrados), regenerar el mapa de Graphify (ver "Mapa del proyecto (Graphify)"). Los cambios de documentación, textos o ajustes menores no lo requieren.

## Architecture

- Scenes own nodes, layout, static geometry, and spawn markers (`PlayerSpawn`); the same-named script finds them by name. Never rebuild in GDScript a wall, platform, or spawn point that belongs in the `.tscn`.
- Global autoloads: `LocalizationManager`, `GameState`, `CharacterManager`, `AudioManager`, `MenuTheme`, `RoomManager`, `InventoryController` y `DevConsole` (consola de desarrollo, solo builds de depuración). Use them instead of inventing new singletons; adding or removing one requires updating `docs/PROJECT_STRUCTURE.md`.
- La consola de desarrollo se abre con `F1` o `` ` `` y se cierra con `Esc`. `map`, `spawn`, `killall` y `heal` solo se ejecutan en el anfitrión o en modo local; `give` modifica el inventario local, que aún no se sincroniza en red. No añadir comandos que muten la partida en clientes sin pasar por una petición al anfitrión.
- Campaign/mission flow is data-driven: `CampaignCatalog.gd` scans `resources/campaigns/*.tres`, with missions in `resources/campaigns/missions/*.tres`; `CampaignRouter.gd` selects and advances. Add a level as a `MissionDefinition` resource plus its scene, not by branching on level names in `Game.gd`.
- `scripts/Gameplay/Game.gd` (`class_name Game`) is the level coordinator. `BastionLevel.gd`, `GharokLevel.gd`, and `TempleLevel.gd` extend it via `extends "res://scripts/Gameplay/Game.gd"`, so changes there affect all three test levels. Put new behavior in the `HUD/`, `Enemies/`, `Missions/`, or `Systems/` modules as the structure guide dictates.
- Multiplayer is host-authoritative ENet: LAN discovery uses UDP `24562`, game traffic uses `24561` by default. Gameplay sync lives in `Game.gd` (player transforms, enemy/party snapshots, session state, client requests, scene changes) and `RoomManager.gd` (rooms, lobby, mission start). Snapshots are chunked below 1,000 bytes and handlers drop late packets; keep that channel split when adding network state.
- UI text uses `tr("UI_KEY")` with `keys,en,es` rows in `translations/ui.csv` (UTF-8). Never branch on language inside screens. The `.translation` binaries are generated from the CSV; run `--import` after editing or the game keeps stale strings.
- Base UI styles live in `resources/ui/DungeonsTheme.tres` (applied from `project.godot`); `scripts/UI/RpgScreenStyle.gd` holds the RPG-screen variants. Give every screen an initial `grab_focus()` and `ui_cancel` handling.
- Saves live in `user://settings.cfg`, `game_progress.cfg`, `characters.cfg`, and `extras_unlocked.cfg` (on Windows under `%APPDATA%\Godot\app_userdata\Dungeons`). Delete them to test first-run and persistence flows.
- Keep GDScript style consistent: tabs, typed parameters/returns, `class_name` on shared classes, `preload(...)` constants at the top for cross-script references.
- Keep code in its owning domain; no ownerless `Utils/` folders. When moving or renaming a script, update `preload`/`extends`, `.tscn` references, and `docs/PROJECT_STRUCTURE.md` in the same change.
- Do not hand-edit Godot `.uid` files or generated `*.translation` files.
- Docs, design notes, and commit messages are written in Spanish.

## Git gotchas

- `assets/`, `addons/`, and most of `extras/` are gitignored; only new files under `extras/catalog/` are tracked automatically (a few `assets/fonts/` files are already tracked). New files there won't show in `git status`; do not "fix" `.gitignore` or force-add them.
- Git still tracks `demo/` and `extras/music/*.wav`; deleting them requires `git rm`. `demo/` is a dead terrain/navigation experiment: do not edit, extend, or reference it. `addons/terrain_3d/` is a local, untracked addon used only by that demo.
- `.gitattributes` normalizes text to LF; `.editorconfig` only sets UTF-8.
