# Estructura del proyecto

Guía rápida para localizar responsabilidades, decidir dónde añadir código y mantener sincronizada la documentación.

## Mapa de carpetas

```text
assets/                         Recursos del juego: audio, fuentes, modelos y texturas
extras/                         Contenido opcional: galería, lore y música
resources/                      Definiciones y recursos de contenido por dominio
  campaigns/                    Campañas y misiones en formato .tres
scenes/                         Escenas Godot organizadas por flujo o dominio
  Campaign/                     Flujo de campaña, lobby, misiones y equipo
  Character/                    Creación, selección y ficha de personaje
  Gameplay/                     Escenas de niveles y juego
  Menu/                         Menú principal y extras
  Multiplayer/                  Salas y selección multijugador
  Settings/                     Pantallas de configuración
scripts/                        Código GDScript organizado por responsabilidad
  Campaign/                     Catálogo, definición y router de campaña
    Data/                       Definiciones de campaña y misión
  Character/                    Datos y flujo de personajes
  Core/                         Estado global y servicios de sesión
  Gameplay/                     Coordinación de partida y reglas de nivel
    Enemies/                    IA, fábrica/spawn y tipos de enemigo
    HUD/                        HUD de partida y paneles de estado
    Missions/                    Flujo objetivo y lógica por misión
    Systems/                    Cámara, oclusión, orbes y utilidades visuales
  Menu/                         Menús y configuración
  Multiplayer/                  Interfaz y coordinación de salas
  Systems/                      Sistemas compartidos del juego
    Inventory/                  Catálogo, datos y widgets del inventario
  UI/                           Controles reutilizables sin reglas de dominio
```

`project.godot` declara los autoloads globales: `GameState`, `CharacterManager`, `AudioManager`, `MenuTheme`, `RoomManager` e `InventoryController`. Si se añade o elimina uno, actualizar este mapa y revisar quién depende de él.

Para la estructura propuesta de objetos, recursos `.tres` y personalización, consultar [docs/CONTENT_ARCHITECTURE.md](CONTENT_ARCHITECTURE.md). Esa guía separa el destino de la arquitectura de las carpetas que ya existen hoy.

Dentro de `assets/models/`, mantener las piezas cosméticas de personajes separadas de los modelos de enemigos. Los actores enemigos compuestos pertenecen a `scenes/Gameplay/Actors/Enemies/`.

## Arquitectura actual

La estructura ya no está centrada en un único `Game.gd` con toda la lógica. El estado actual del prototipo es:

- `CampaignCatalog.gd` carga campañas y misiones desde `resources/campaigns/*.tres`.
- `CampaignRouter.gd` selecciona la campaña activa, encuentra la misión actual y avanza al siguiente nivel.
- `GameState.gd` conserva `active_campaign_id`, `campaign_mission_index`, `selected_mission_id` y demás estado de sesión.
- `Game.gd` sigue siendo el coordinador de nivel, pero delega en `GameEnemySystem.gd`, `MissionFlow.gd` y `GameplayHUD.gd`.
- `GameVisuals.gd` crea y actualiza los elementos visuales del personaje: cuerpo, indicador de dirección, salud de aliados y cubo de color del arma.

La campaña y la misión ya son datos, no scripts hardcodeados por nombre de nivel. La ruta de misión se resuelve con `CampaignDefinition` y `MissionDefinition`, y el router comparte el mismo punto de entrada para cualquier campaña nueva.

## Dónde va el código

| Si el cambio… | Ubicación | Ejemplos actuales |
| --- | --- | --- |
| Guarda estado global de sesión o sirve a varios dominios | `scripts/Core/` | `GameState.gd`, `CharacterManager.gd`, `AudioManager.gd` |
| Implementa una pantalla o paso de campaña | `scripts/Campaign/` | `Lobby.gd`, `MissionsBoard.gd`, `TeamManager.gd`, `CampaignCatalog.gd`, `CampaignRouter.gd` |
| Define datos de la campaña o la misión | `scripts/Campaign/Data/` | `CampaignDefinition.gd`, `MissionDefinition.gd` |
| Define datos o flujo del personaje | `scripts/Character/` | `CharacterData.gd`, `CharacterCreation.gd`, `CharacterSelect.gd` |
| Coordina partida, combate y flujo de nivel | `scripts/Gameplay/Game.gd` | `_ready()`, `_process()`, `_handle_player_input()`, ` _start_wave()` |
| Gestiona enemigos, spawns y IA | `scripts/Gameplay/Enemies/` | `GameEnemySystem.gd` |
| Gestiona el HUD y los paneles de misión | `scripts/Gameplay/HUD/` | `GameplayHUD.gd` |
| Gestiona objetivos y reglas por misión | `scripts/Gameplay/Missions/` | `MissionFlow.gd` |
| Es comportamiento visual/físico auxiliar | `scripts/Gameplay/Systems/` | `GameVisuals.gd`, `GameCamera.gd`, `GameWallOcclusion.gd`, `GameHealthOrbs.gd` |
| Es una regla exclusiva de un nivel | Script de ese nivel en `scripts/Gameplay/` | `BastionLevel.gd`, `GharokLevel.gd`, `TempleLevel.gd` |
| Es lógica compartida del inventario/tienda | `scripts/Systems/` o `scripts/Systems/Inventory/` | `InventorySystem.gd`, `ItemCatalog.gd`, `Shop.gd` |
| Es un control genérico, reutilizable y sin reglas de dominio | `scripts/UI/` | `InventoryDropArea.gd`, `RpgScreenStyle.gd` |
| Es el árbol, layout, geometría fija o punto de entrada de una escena | `scenes/<dominio>/` | `PlayerSpawn`, `Floor`, `GharokFinalRoom`, `RitualBase` |

**Reglas prácticas**

- Mantener la geometría estática, los `Marker3D` y la composición visual fija en `.tscn`; el script consulta esos nodos por nombre. No reconstruir en GDScript una pared, plataforma o spawn que ya pertenece a la escena.
- `Game.gd` coordina sistemas y estado de partida, pero debe delegar comportamiento específico a los módulos propios de dominio.
- Un sistema auxiliar debe tener una responsabilidad clara y una API pública pequeña. Ponerlo junto al dominio que lo usa; no crear carpetas genéricas como `Utils` sin un dueño concreto.
- Mantener las reglas exclusivas de una misión en su script de nivel o en `MissionFlow.gd` cuando corresponda; no mezclar lógica de campaña con lógica de combate.
- Los archivos `.uid` son metadatos de Godot: no editarlos manualmente ni usarlos para documentar lógica.
- Al mover o renombrar scripts, actualizar referencias `preload`, `extends`, recursos en `.tscn` y esta guía en el mismo cambio.

## Estado real del refactor

El refactor ya ha dejado implantadas varias extracciones clave:

- La campaña se carga desde recursos y avanza con `CampaignRouter.gd`.
- El flujo de objetivos por misión vive en `MissionFlow.gd`.
- La IA y spawns de enemigos están encapsulados en `GameEnemySystem.gd`.
- El HUD de partida vive en `GameplayHUD.gd`.
- El visual de arma/cubo en jugador y enemigos se recrea con `GameVisuals.gd` y el sistema de enemigos, evitando que desaparezca durante la actualización visual.

Todavía no está todo migrado a una arquitectura totalmente limpia: `Game.gd` sigue manejando parte de la geometría y del ciclo de juego, y la geometría fija de algunos niveles puede seguir repartida entre escena y runtime. La intención es mantener la estructura modular ya aplicada y seguir reduciendo la dependencia directa de `Game.gd` sin romper el flujo de prototipo.

## Índice de funciones

El índice apunta a los puntos de entrada y a los sitios donde normalmente se implementan cambios. Para métodos secundarios, buscar por el nombre indicado en el archivo enlazado.

| Funcionalidad | Archivo y funciones principales |
| --- | --- |
| Carga y selección de campañas/misiones | [`CampaignCatalog.gd`](../scripts/Campaign/CampaignCatalog.gd), [`CampaignRouter.gd`](../scripts/Campaign/CampaignRouter.gd): `get_campaigns()`, `start_campaign()`, `advance_to_next_mission()` |
| Estado global de sesión | [`GameState.gd`](../scripts/Core/GameState.gd): `active_campaign_id`, `campaign_mission_index`, `selected_mission_id`, `reset_input_bindings()` |
| Inicialización, loop y coordinación general | [`Game.gd`](../scripts/Gameplay/Game.gd): `_ready()`, `_process()`, `_handle_player_input()`, `_check_mission_end()` |
| IA, spawn y composición de enemigos | [`GameEnemySystem.gd`](../scripts/Gameplay/Enemies/GameEnemySystem.gd): `spawn_enemy()`, `spawn_final_boss()`, `handle_enemy_ai()` |
| Objetivos de misión y reglas por nivel | [`MissionFlow.gd`](../scripts/Gameplay/Missions/MissionFlow.gd): `update_objective()`, `setup_level_geometry()`, `is_mission_complete()` |
| HUD de partida y result panel | [`GameplayHUD.gd`](../scripts/Gameplay/HUD/GameplayHUD.gd): `setup()`, `_create_hud()`, `refresh()`, `_on_next_mission_pressed()` |
| Apariencia de actores, barras y color de arma | [`GameVisuals.gd`](../scripts/Gameplay/Systems/GameVisuals.gd): `add_player_visuals()`, `add_enemy_visuals()`, `update_weapon_visual()`, `update_combatant_attack_visual()` |
| Cámara, orbes y oclusión | [`GameCamera.gd`](../scripts/Gameplay/Systems/GameCamera.gd), [`GameHealthOrbs.gd`](../scripts/Gameplay/Systems/GameHealthOrbs.gd), [`GameWallOcclusion.gd`](../scripts/Gameplay/Systems/GameWallOcclusion.gd) |
| Lobby, selección de equipo y misión | [`Lobby.gd`](../scripts/Campaign/Lobby.gd), [`MissionsBoard.gd`](../scripts/Campaign/MissionsBoard.gd), [`LevelSelection.gd`](../scripts/Campaign/LevelSelection.gd) |
| Creación/selección/datos de personaje | [`CharacterCreation.gd`](../scripts/Character/CharacterCreation.gd), [`CharacterSelect.gd`](../scripts/Character/CharacterSelect.gd), [`CharacterData.gd`](../scripts/Character/CharacterData.gd) |
| Inventario, equipo y objetos | [`Inventory.gd`](../scripts/Systems/Inventory.gd), [`InventorySystem.gd`](../scripts/Systems/InventorySystem.gd), [`ItemCatalog.gd`](../scripts/Systems/Inventory/ItemCatalog.gd) |
| Menú y ajustes | [`MainMenu.gd`](../scripts/Menu/MainMenu.gd), [`Settings.gd`](../scripts/Menu/Settings.gd), [`ControlsSettings.gd`](../scripts/Menu/ControlsSettings.gd) |
| Salas multijugador | [`RoomManager.gd`](../scripts/Multiplayer/RoomManager.gd), [`RoomBrowser.gd`](../scripts/Multiplayer/RoomBrowser.gd), [`RoomCreation.gd`](../scripts/Multiplayer/RoomCreation.gd) |

## Escenas

Las escenas se agrupan por el flujo que presentan y suelen compartir nombre con su script controlador. La escena define nodos, layout, geometría fija y marcadores; el script conecta esos elementos y ejecuta sus reglas.

Para Gameplay, consultar `scenes/Gameplay/Game.tscn`, `BastionLevel.tscn`, `GharokLevel.tscn` y `TempleLevel.tscn`. Los puntos de aparición se llaman `PlayerSpawn`; objetivos de nivel como `GharokFinalRoom` y `RitualBase` se consultan desde los scripts de misión.

## Cambios a esta guía

Actualizar esta página cuando cambie una responsabilidad de carpeta, se extraiga un sistema, se renombre una escena/script o se añada un autoload. Mantener el índice centrado en funciones de entrada y propietarios de comportamiento, no en enumerar cada método privado.
