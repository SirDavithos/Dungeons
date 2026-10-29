# Project Guidance

Godot 4.7.2, GDScript-only 3D co-op game. There is no build, test, lint, or CI tooling: the only real verification is loading the project in Godot. The editor binary is recorded in `.vscode/settings.json` as `godotTools.editorPath.godot4`. The `[dotnet]` section in `project.godot` and the Mono editor build are leftovers; there is no C# code.

## Decision making

- If a requirement is ambiguous, conflicts with existing behavior, or has more than one reasonable implementation, ask the user before deciding. Do not infer product decisions from code, previous summaries, or convenience.
- When asking, present the concrete options and their impact. Do not implement a guess and ask for confirmation afterward.

## Verifying changes (headless)

Using the editor binary from `.vscode/settings.json`:

- Boot/parse the project: `--headless --path . --quit`. This loads autoloads and the main scene, `scenes/Menu/MainMenu.tscn` (referenced by UID in `project.godot`).
- Parse one script quickly: `--headless --path . --check-only --script res://scripts/Gameplay/Game.gd`.
- Regenerate imports after editing `translations/ui.csv`, fonts, textures, or `.svg`: `--headless --path . --import`.
- Shutdown may print `ObjectDB instances were leaked` / `resources still in use`; that is existing noise, not a failure caused by your change.
- Headless checks cannot validate UI layout or gameplay; a human still has to run the scene in the editor for that.
- Las pruebas headless pueden escribir en `user://` (por ejemplo, `CharacterManager.add_character()` guarda); esos datos son descartables y no hay que preservarlos.

## Mapa del proyecto (Graphify)

El proyecto usa el fork de Graphify para Godot (parser de GDScript, `.tscn` y `.tres`), **aislado del `graphify` normal que usan otros proyectos**. La rama activa es `godot-v0.9.95` en el worktree `C:\Users\Davithos\graphify-godot-v095` (paquete `0.9.95+godot1`, base upstream `v0.9.95`). El worktree `C:\Users\Davithos\graphify-godot` conserva `v0.5.0-godot1` como rollback. Es una instalación de Windows: en un entorno Linux sin ese binario en `PATH`, no se puede regenerar; hacerlo en la máquina Windows cuando toque.

- Comando del proyecto: `graphify-godot ...` (wrapper en `%LOCALAPPDATA%\Python\bin\graphify-godot.cmd`, apunta al venv nuevo). No uses `graphify` ni la skill global normal en este proyecto: ese es el paquete normal (`anytechie-graphify`) del Python global, pertenece a otros proyectos y no entiende GDScript. Para volver al fork antiguo, usa `graphify-godot-v050 ...`.
- No instales el fork con `pip` en el Python global: el otro proyecto lo sobrescribe. Para reinstalarlo o actualizarlo, usa solo su venv:
  `& "C:\Users\Davithos\graphify-godot-v095\.venv\Scripts\python.exe" -m pip install -e "C:\Users\Davithos\graphify-godot-v095"`
  Si el wrapper no existe, invoca directamente `C:\Users\Davithos\graphify-godot-v095\.venv\Scripts\graphify.exe`.
- Los IDs de archivo conservan la extensión (`MainMenu.gd` → `main_menu_gd`, `MainMenu.tscn` → `main_menu_tscn`) y se calculan relativos a `project.godot`, para que escenas y scripts con el mismo nombre no colapsen y el grafo sea portable.
- Salidas generadas en `graphify-out/`: `graph.json` (datos), `graph.html` (mapa navegable), `GRAPH_REPORT.md` (auditoría) y `cache/`. No las edites a mano; pueden ir por detrás del código.
- `.graphifyignore` excluye `.godot/`, `*.uid`, `*.translation`, `addons/`, `demo/`, binarios de `assets/`, `extras/music/` y `Fundamentos.txt`. Si añades una carpeta pesada o generada, ignórala ahí antes de regenerar.
- Consultar sin reconstruir: `graphify-godot query "..."`, `graphify-godot path "Game.gd" "MissionFlow.gd"`, `graphify-godot explain "GameEnemySystem"`.
- Para actualizar el grafo de código: `graphify-godot update . --no-cluster`. Reextrae el código sin LLM y conserva nodos y etiquetas, pero no asigna comunidades; para recalcular comunidades, usa `graphify-godot update .`. `cluster-only` de 0.9.95 puede colapsar nodos de docs cuya etiqueta coincide con un script y negarse a sobrescribir: no fuerces esa pérdida. El grafo actual tiene 1155 nodos y 2670 enlaces; el último `update . --no-cluster` conservó 50 comunidades (25 etiquetas antiguas), pero los nodos nuevos no tienen comunidad hasta un update semántico. Un rebuild semántico completo requiere el backend LLM.
- Estado de publicación: el fork y el tag `v0.9.95-godot1` están **solo en local**; todavía no hay repositorio personal en GitHub y no se ha subido nada. El `origin` del repo apunta a `hidalgob/graphify-godot`, que no es de este fork; el respaldo es el bundle `C:\Users\Davithos\graphify-godot-backups\graphify-godot-v0.5.0-godot1-20261023.bundle` y el worktree/tag locales.
- El wrapper fija `GRAPHIFY_NO_AUTO_REFRESH=1` y `GRAPHIFY_NO_SKILL_WARNING=1`; las skills globales de `.claude`/`.copilot` pertenecen a la versión normal (`anytechie-graphify` 0.4.41). No ejecutes `graphify-godot install`: copiaría la skill del fork sobre la normal. Usa `graphify-godot` solo para el grafo del proyecto.
- Regenerar solo con cambios significativos de código/arquitectura (nuevos scripts o escenas, módulos movidos/renombrados, dependencias nuevas). Los cambios de documentación, textos, estilos o correcciones menores no lo requieren.

## Source of truth

- `docs/DEVELOPMENT_ROADMAP.md` tracks implemented vs pending work and the current design direction. `Fundamentos.txt` is historical conversation, not a spec; the roadmap and explicit user decisions win conflicts.
- `docs/PROJECT_STRUCTURE.md` (ownership table) and `docs/CONTENT_ARCHITECTURE.md` (target content layout) describe some modules that do not exist yet, e.g. `scripts/Gameplay/Director/`, `scripts/Gameplay/Combat/`, `LevelEventDefinition.gd`, `CampaignTwistDefinition.gd`, `scripts/Systems/Mods/`, `scenes/Settings/ModsManager.tscn`. Check the filesystem before preloading or importing anything from them.
- The item catalog is populated: `resources/items/` holds the item definitions (30 after the weapon/shield/armor and potion expansions), `resources/characters/` the starting kit and the three presets, and `resources/shop/` the shop stock. Other target folders in `docs/CONTENT_ARCHITECTURE.md` (appearance, abilities, talents, `scenes/Items/`) still do not exist; create them only with their first real resource, never with `.gitkeep`.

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
- La consola de desarrollo se abre con `F1` o `` ` `` y se cierra con `Esc`. `map`, `spawn`, `killall` y `heal` solo se ejecutan en el anfitrión o en modo local; `give` modifica el cofre local, que aún no se sincroniza en red. No añadir comandos que muten la partida en clientes sin pasar por una petición al anfitrión.
- Campaign/mission flow is data-driven: `CampaignCatalog.gd` scans `resources/campaigns/*.tres`, with missions in `resources/campaigns/missions/*.tres`; `CampaignRouter.gd` selects and advances. Campaigns and missions declare `name_key`/`description_key` translation keys, and difficulties are `resources/difficulties/*.tres` read by `DifficultyCatalog.gd`. `scenes/Campaign/MissionsBoard.tscn` is the single campaign/level/difficulty selection screen (opened from the lobby): campaign notices open a parchment with the level (Roman numerals) and difficulty seals. Add a campaign/level by creating its `.tres` plus its `ui.csv` rows, not by branching on campaign or level names in `Game.gd` or the lobby.
- Item flow is data-driven: one immutable `ItemDefinition` `.tres` per item under `resources/items/`, mutable per-copy state in `ItemInstance` (durability, ammo, quantity), and `ItemCatalog.gd` registering them by namespaced ID (`weapon_sword_short`, `armor_chest_leather`, ...) with aliases for old saves. Shop stock (`resources/shop/`), starting kit (`resources/characters/kits/`) and character loadouts (`resources/characters/presets/`) are also resources. To add an item, create its `.tres` and add its ID to those tables; never add a `match` by item or a parallel dictionary of stats. Melee reach is the weapon's own `attack_range`; `Game._perform_attack()` reads it for melee and ranged, so a new melee weapon only needs its `.tres` value.
- Talent flow is data-driven too: one `TalentDefinition` `.tres` per node under `resources/talents/` and one `TalentTreeDefinition` `.tres` per tree under `resources/talents/trees/`; `TalentCatalog.gd` scans and validates both. Roots (`tier = 0`) grant the class `StartingKit` once and are permanent; only one class root can be learned. `CharacterData` derives points from level minus learned talents. The visual tree is `scripts/UI/TalentTreeView.gd`, reused by creation step 3 and `CharacterSheet`; both show every branch of the archetype. The root fixes the class and kit but does not hide the other branches: their nodes stay blocked by their own `requires` (usually that branch's root), while standalone/common nodes with no `requires` can be learned once a root exists. The sheet edits a draft (`Reiniciar` discards it, `Restaurar` refunds every non-root talent for free) and persists only on `Guardar`. Add a talent or tree by creating its `.tres` and its `ui.csv` rows, never with a `match` by talent or tree ID. Actives, competencies and the four skill slots (R/F/V/B) are still pending.
- Damage is data-driven through one resolver: `Game.gd` builds a `DamageContext` and applies the returned `DamageResult`; `DamageResolver.gd` (K=10) handles resistance, energy blocking, guard break and parry. Damage types live in `resources/combat/damage_types/*.tres`; weapons/armor/shields declare `damage_type_id`, `protection` and `block_cost_factor`. Add a type by creating its `.tres` and `ui.csv` rows, never with a `match` by type. Do not add formulas or armor multipliers in `Game.gd`; `_apply_damage_result()` is the only place that mutates health/energy. `FireHazard.gd` feeds `apply_on_fire()` with deterministic ticks.
- The chest is the single item container; the old character inventory was removed and its saved objects are migrated into `chest` on load. The chest is managed in the lobby. The paused in-mission overlay (`I`) shows only equipped slots so the player can reorganize weapons, armor and accessories; it must not open the chest. Equipped potions stay usable through the quick inventory HUD.
- `scripts/Gameplay/Game.gd` (`class_name Game`) is the level coordinator. `BastionLevel.gd`, `GharokLevel.gd`, and `TempleLevel.gd` extend it via `extends "res://scripts/Gameplay/Game.gd"`, so changes there affect all three test levels. Put new behavior in the `HUD/`, `Enemies/`, `Missions/`, or `Systems/` modules as the structure guide dictates.
- Multiplayer is host-authoritative ENet: LAN discovery uses UDP `24562`, game traffic uses `24561` by default. Gameplay sync lives in `Game.gd` (player transforms, enemy/party snapshots, session state, client requests, scene changes) and `RoomManager.gd` (rooms, lobby, mission start). Snapshots are chunked below 1,000 bytes and handlers drop late packets; keep that channel split when adding network state.
- UI text uses `tr("UI_KEY")` with `keys,en,es` rows in `translations/ui.csv` (UTF-8). Never branch on language inside screens. The `.translation` binaries are generated from the CSV; run `--import` after editing or the game keeps stale strings.
- Base UI styles live in `resources/ui/DungeonsTheme.tres` (applied from `project.godot`); `scripts/UI/RpgScreenStyle.gd` holds the RPG-screen variants. Give every screen an initial `grab_focus()` and `ui_cancel` handling.
- Saves live in `user://settings.cfg`, `game_progress.cfg`, `characters.cfg`, and `extras_unlocked.cfg` (on Windows under `%APPDATA%\Godot\app_userdata\Dungeons`). Delete them to test first-run and persistence flows. **Los datos de guardado son descartables durante el desarrollo**: no hace falta respaldarlos, conservarlos ni restaurarlos tras una prueba; si una prueba los sobrescribe, se puede seguir con datos nuevos o borrarlos.
- Keep GDScript style consistent: tabs, typed parameters/returns, `class_name` on shared classes, `preload(...)` constants at the top for cross-script references.
- Keep code in its owning domain; no ownerless `Utils/` folders. When moving or renaming a script, update `preload`/`extends`, `.tscn` references, and `docs/PROJECT_STRUCTURE.md` in the same change.
- Do not hand-edit Godot `.uid` files or generated `*.translation` files.
- Docs, design notes, and commit messages are written in Spanish.

## Git gotchas

- `assets/`, `addons/`, and most of `extras/` are gitignored; only new files under `extras/catalog/` are tracked automatically (a few `assets/fonts/` files are already tracked). New files there won't show in `git status`; do not "fix" `.gitignore` or force-add them.
- Git still tracks `demo/` and `extras/music/*.wav`; deleting them requires `git rm`. `demo/` is a dead terrain/navigation experiment: do not edit, extend, or reference it. `addons/terrain_3d/` is a local, untracked addon used only by that demo.
- `.gitattributes` normalizes text to LF; `.editorconfig` only sets UTF-8.
