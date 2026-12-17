# Estructura del proyecto

Guía rápida para localizar responsabilidades, decidir dónde añadir código y mantener sincronizada la documentación.

## Mapa de carpetas

```text
assets/                         Recursos del juego: audio, fuentes, modelos y texturas
extras/                         Contenido opcional: galería, lore, música y coleccionables desbloqueables
  lore/                         Páginas, libros y documentos del mundo
  gallery/                      Imágenes y rollos de pintura
  music/                        Temas de zona y pistas desbloqueables
  catalog/                      Catálogo de metadatos en catalog.json
mods/                           Paquetes de mods por ID, con manifiesto y contenido
resources/                      Definiciones y recursos de contenido por dominio
  campaigns/                    Campañas y misiones en formato .tres
  combat/damage_types/          Tipos de daño .tres (slashing, piercing, bludgeoning, fire ambiental)
  abilities/                    Habilidades activas .tres (spells/, combat_techniques/)
  difficulties/                 Perfiles de dificultad en formato .tres
  enemies/                      Tipos de enemigo .tres (goblin_melee, goblin_warrior, goblin_archer)
  enemies/abilities/             Perfiles reutilizables de habilidades especiales .tres
  enemies/equipment/            Perfiles de equipo de enemigo .tres (ranura -> ItemDefinition)
  enemies/ai/                   Perfiles de IA .tres (distancia deseada, retirada, reposicionamiento)
  terrain/                      Assets compartidos de Terrain3D (goblin_terrain_assets.tres)
  level_events/                 Eventos de nivel .tres (crescendo, gauntlet) que colocan las escenas
  ui/                           Tema compartido de la interfaz y estilos base
translations/                    Catálogos CSV de traducción; claves estables por idioma
scenes/                         Escenas Godot organizadas por flujo o dominio
  Campaign/                     Flujo de campaña, lobby, misiones y equipo
  Character/                    Creación, selección y ficha con árbol de talentos
  Gameplay/                     Escenas de niveles y juego
    Actors/                     Prefabs de actores de party
      PartyActor.tscn           Cuerpo, flecha, barra de vida y cubo de arma del jugador, bots y réplicas
    Combat/                     Efectos de combate
      Projectile.tscn           Esfera del proyectil; el runtime solo aplica color y trayectoria
    Enemies/                    Enemigos y botín
      EnemyCorpse.tscn          Cadáver con botín
    GoblinForest/               Niveles del slice goblin y datos de Terrain3D por misión
    HUD/                        Estructura estática del HUD de partida
    Items/                      Objetos del mundo
      GroundWeapon.tscn         Arma o escudo caído
    Systems/                    Objetos auxiliares de partida
      HealthOrb.tscn            Orbe de salud físico
  Menu/                         Menú principal y extras
  Multiplayer/                  Salas y selección multijugador
  Settings/                     Pantallas de configuración
    ModsManager.tscn             Administrador de mods (objetivo, aún no implementado)
scripts/                        Código GDScript organizado por responsabilidad
  Campaign/                     Catálogo, definición y router de campaña
    Data/                       Definiciones de campaña, misión y dificultad
  Character/                    Datos y flujo de personajes
    CharacterPreset.gd          Plantilla .tres de los perfiles de prueba
  Core/                         Estado global, servicios de sesión y LocalizationManager
    CharacterManager.gd         Perfiles persistidos en user://characters.cfg
    GameState.gd                Campaña/dificultad, ajustes, bots del lobby y Extras en user://
  Gameplay/                     Coordinación de partida y reglas de nivel
    GoblinForestLevel.gd        Base provisional de los cuatro niveles goblin: misión, refugio de salida y eventos
    LevelEvents/                Encuentros de nivel reutilizables
      LevelEventDefinition.gd   Datos de un evento: tipo, enemigos, oleadas, tope de vivos y cadencia
      LevelEventTrigger.gd      Nodo de escena que lanza un evento por proximidad o al empezar el nivel
    Director/                   Dirección de la partida, presión, perfiles y modo activo
      GameDirector.gd           Director del juego: presión, horda, roster de campaña y decisiones de aparición dinámica
      GameModeDefinition.gd     Definición de arena, versus u otro modo
      DirectorProfile.gd        Perfil de ritmo, presión y composición de especiales; límite de cuatro cupos dinámicos
      MatchRules.gd             Reglas de victoria, equipos, duración y objetivos
    Enemies/                    IA, fábrica/spawn y tipos de enemigo
      EnemyDefinition.gd        Datos de un tipo de enemigo: categoría excluyente, stats, aspecto, sentidos, equipo, IA y habilidades
      EnemyEquipmentProfile.gd  Ranura -> ItemDefinition del equipo de un enemigo; el spawn crea ItemInstance
      EnemyAIProfile.gd         Espera a distancia: distancia deseada, retirada, reposicionamiento
      EnemyPounceProfile.gd     Datos configurables del pounce compartido del Lobo
      EnemyAttacks.gd           Ataque enemigo (melee/parry/jefe, daño al jugador y a aliados), daño y empuje del pounce, proyectiles de enemigo y de bot
      EnemyCatalog.gd           Escanea resources/enemies/*.tres y resuelve id -> definición
      EnemySenses.gd            Sentidos por enemigo: cono de visión, oído y memoria de actores
      EnemyCorpse.gd            Cadáver con botín: contenedor del mundo (`loot_id`, `display_ids`) que abre el menú de equipo; el diseño final aprobado lo sustituye por pickups
      EnemySpecialRole.gd       Roles mecánicos exclusivos de `special`, reutilizables entre criaturas (grabber, horde-puller, disruptor, igniter, Tank)
    HUD/                        HUD de partida y paneles de estado
    Items/                      Objetos del mundo
      GroundWeapon.gd           Arma o escudo caído: contenedor del mundo que abre el menú de equipo
      WorldLoot.gd              Muerte de enemigo, cadáver y arma caída como contenedores, intercambio y réplica de ids
    Missions/                    Flujo objetivo, segmentos, eventos y cierre de misión
    Systems/                    Cámara, oclusión, orbes, ciclo de party y utilidades visuales
      FireHazard.gd             Hazard de fuego: refresca `on_fire` y aplica ticks vía Game
      NoiseSystem.gd            Cola de ruido del tick y emisión periódica de la party (pasos según peso de armadura)
      PartyLifecycle.gd         Daño a party, derribo/critical/muerto, sangrado, reanimación, rescate de bot y curación
      PartySpawn.gd             Creación del jugador, bots del lobby (equipo guardado o kit) y avatares remotos
      PartySync.gd              Instantánea de party del anfitrión: entradas, lotes troceados y réplicas de bot en clientes
      EnemySync.gd              Instantáneas de enemigos y de sesión: troceador MTU, lotes, réplicas y poda
      InventorySync.gd          Inventario remoto: transferencia troceada, validación, aceptación y reenvío autoritativo
      RemotePlayers.gd          Transformaciones remotas y peticiones de combate validadas del anfitrión
      DebugCommands.gd          Comandos de depuración de la partida (escena `DebugCommands.tscn`, instanciada en `_ready`)
      QuickInventory.gd         Accesos rápidos 1-4 y rueda: categorías, consumibles de faltiqueras y uso
    Combat/                     Daño, estados temporales y reacciones comunes de actores
      DamageContext.gd          Entrada única del resolver (fuente, objetivo, bruto, tipo, tags)
      DamageResult.gd           Salida del resolver (daño final, bloqueo, parry, energía)
      DamageTypeDefinition.gd   Tipo de daño data-driven (usa_armor, resistencias, tags)
      DamageTypeCatalog.gd      Escanea resources/combat/damage_types/*.tres
      ActorCombatProfile.gd     Resistencia base, armadura, resistencias y protection
      DamageResolver.gd         Fórmula K=10, bloqueo con energía y parry
      Projectile.gd             Proyectil real: vuelo, primer impacto y callback de daño
      PlayerCombat.gd           Ataque/empuje del jugador local y remoto, cono melee, fuego amigo e impactos de proyectil
      AbilityExecutor.gd        Habilidades activas de las ranuras R/F/V/T: validación (aprendida, equipo, recurso, cooldown) y ejecución por efecto
  Menu/                         Menús y configuración
  Multiplayer/                  Descubrimiento LAN, transporte ENet e interfaz/coordinación de salas
  Systems/                      Sistemas compartidos del juego
    InventoryController.gd      Cofre/equipo activo y persistencia por perfil
    InventorySystem.gd          Reglas del cofre/equipo, guardado y validación de instantáneas de red
    DevConsole.gd               Consola de desarrollo (solo builds de depuración)
    Inventory/                  Widgets de inventario y equipo
      InventoryItemIcon.gd
      InventorySlotControl.gd
    Items/                      Definición, instancia, efectos y catálogo de objetos
      ItemDefinition.gd
      ItemInstance.gd
      ItemEffect.gd
      ItemCatalog.gd
      StartingKit.gd
    Shop/                       Pantalla de tienda y surtido por recursos
      Shop.gd
      ShopStock.gd
    Talents/                    Talentos, ramas, habilidades y catálogos (contenido en resources/talents/ y resources/abilities/)
      TalentDefinition.gd
      TalentTreeDefinition.gd
      TalentCatalog.gd
      AbilityDefinition.gd
      AbilityCatalog.gd
    CurrencySystem.gd           Conversión y normalización de oro, plata y cobre
    Mods/                       Descubrimiento, manifiestos, carga y compatibilidad de mods
    Extras/                     Lectura y validación del catálogo de extras
      ExtrasCatalog.gd          Carga extras/catalog/catalog.json
  UI/                           Controles reutilizables sin reglas de dominio
    DifficultySeal.gd           Sello de dificultad dibujado por código (pergamino de campaña)
    TalentTreeView.gd           Árbol visual reutilizable: layout por tier/requires, nodos, comunes y clics
```

`project.godot` declara los autoloads globales: `LocalizationManager`, `GameState`, `CharacterManager`, `AudioManager`, `MenuTheme`, `RoomManager`, `InventoryController` y `DevConsole` (consola de depuración). Si se añade o elimina uno, actualizar este mapa y revisar quién depende de él.

### Localización

El idioma se selecciona en Ajustes y lo administra `LocalizationManager.gd`, que configura `TranslationServer` y persiste el locale en `user://settings.cfg`. En el mismo archivo, `GameState.gd` guarda `[audio]`, `[graphics]` y `[controls] bindings`: `AudioManager.gd` crea los buses Master/Music/SFX/Microphone y aplica los volúmenes y el estado del micrófono al arrancar, y `MainMenu.gd` reaplica la combinación gráfica guardada con `GraphicsSettings.apply_saved_settings()`. Los locales iniciales son `es` (Español) y `en` (English). `GameState.language` conserva una propiedad compatible para los scripts existentes; los textos nuevos deben usar claves estables con `tr("UI_KEY")` y sus traducciones deben agregarse a `translations/ui.csv`, no mediante condicionales por idioma en cada pantalla. Migrar los textos existentes por módulos, sin mezclar claves de traducción con IDs de contenido o de guardado.

Para la estructura propuesta de objetos, recursos `.tres` y personalización, consultar [docs/CONTENT_ARCHITECTURE.md](CONTENT_ARCHITECTURE.md). El catálogo de objetos, los kits, los presets, el surtido de tienda y los talentos ya están implementados como recursos; esa guía sigue separando lo existente del destino de apariencia, habilidades activas y combate.

Dentro de `assets/models/`, mantener las piezas cosméticas de personajes separadas de los modelos de enemigos. Los actores enemigos compuestos pertenecen a `scenes/Gameplay/Actors/Enemies/`.

## Arquitectura actual

La estructura ya no está centrada en un único `Game.gd` con toda la lógica. El estado actual del prototipo es:

- `CampaignCatalog.gd` carga campañas y misiones desde `resources/campaigns/*.tres` y `resources/campaigns/missions/*.tres`. Una campaña sin misiones se descarta para que el tablero no muestre un pergamino vacío.
- `CampaignRouter.gd` selecciona la campaña activa, encuentra la misión actual y avanza al siguiente nivel.
- `MissionsBoard.gd` es la única pantalla de selección: muestra las campañas como anuncios de pergamino y, al abrir una, permite elegir nivel (números romanos) y dificultad (sellos). La elección vuelve al lobby; `Lobby.gd` arranca la campaña guardada en `GameState.selected_campaign_id`.
- Los cuatro niveles del slice goblin viven en `scenes/Gameplay/GoblinForest/` (`ArrivalToTheForest`, `OccupiedRuins`, `GoblinCave`, `PrisonerRescue`). Comparten `GoblinForestLevel.gd`, que lee `mission_id` y busca `MissionExit`; la victoria es un refugio tipo L4D: el `MissionExit` es un `Area3D` con una caja editable (`Shape`) y la misión solo termina cuando el jugador y todos los aliados no muertos están dentro. Un derribado cuenta dentro y bloquea fuera; su sangrado (240 puntos a 2/s) lo mata si nadie lo levanta. La comprobación es por posición porque el derribado lleva el colisionador desactivado. La presión enemiga sale de los `LevelEventTrigger` de la escena (con un `LevelEventDefinition` de `resources/level_events/`): los crescendos son finitos y los gauntlets tienen tope de enemigos vivos, así que nunca se spawnea sin límite. Los enemigos aparecen fuera de la vista del equipo. El suelo es un Terrain3D plano: los datos de cada misión están en `scenes/Gameplay/GoblinForest/terrain/<mission_id>/` y todas las escenas comparten `resources/terrain/goblin_terrain_assets.tres`.
- `DifficultyCatalog.gd` carga los perfiles de `resources/difficulties/*.tres`; cada `DifficultyDefinition` declara su `name_key` y `seal_count`. La dificultad todavía no altera el gameplay.
- `GameState.gd` conserva `active_campaign_id`, `campaign_mission_index`, `selected_campaign_id`, `selected_mission_id`, `current_mode`, `selected_difficulty_id`, el personaje seleccionado y los bots del lobby en `user://game_progress.cfg`. La campaña actual se persiste, pero todavía no hay historial de misiones completadas ni reglas completas de reanudación. `lobby_bot_slots` y `lobby_closed_slots` guardan qué perfil ocupa cada ranura de party (1 a 3) y si está cerrada; en salas online no se persisten. `managed_character_slot` es estado de UI efímero: indica qué perfil administran ficha, talentos, inventario y tienda (`-1` = personaje jugable) y se limpia al entrar al lobby o a la partida.
- `CharacterManager.gd` carga y guarda los perfiles en `user://characters.cfg`; `InventoryController.gd` mantiene el cofre y el equipo activos por perfil. La tienda notifica los cambios para persistir las compras junto con el oro.
- El contenido de objetos es data-driven: `ItemCatalog.gd` escanea `resources/items/**/*.tres` y registra cada `ItemDefinition` por id, incluidas las faltiqueras de `resources/items/pouches/`; `resources/characters/kits/default_kit.tres` es el kit de respaldo y los kits de clase de `resources/characters/kits/` son el equipo inicial que entrega la raíz del talento, `resources/shop/bastion_stock.tres` el surtido de la tienda y `resources/characters/presets/*.tres` los tres perfiles de prueba, que heredan el kit de su raíz. Añadir un objeto no requiere editar un `match` ni los consumidores.
- El contenido de talentos también es data-driven: `TalentCatalog.gd` escanea `resources/talents/**/*.tres` para los talentos y `resources/talents/trees/*.tres` para las seis ramas; cada `TalentDefinition` declara rama, nivel mínimo, requisitos, kit inicial (solo la raíz) y bonus pasivos, y cada `TalentTreeDefinition` declara arquetipo, `name_key` y `description_key`. `CharacterData` deriva los puntos de `nivel - talentos`, `TalentCatalog` valida los desbloqueos y `TalentTreeView.gd` los edita solo en la ficha (el árbol completo); la creación solo lista las raíces como elección de clase inicial; añadir una rama o un talento es crear sus `.tres` y sus filas en `translations/ui.csv`, sin `match` por id. La ficha muestra las tres ramas del arquetipo: la raíz fija la clase y el kit, pero las demás siguen visibles y sus nodos quedan bloqueados por sus `requires` (normalmente su propia raíz); los comunes sin requisitos se pueden elegir tras la raíz. Los personajes nuevos no tienen kit hasta que aprenden la raíz, y Lobby/Campaña exigen esa raíz; la ficha edita un borrador y solo lo guarda al pulsar Guardar, donde «Reiniciar» descarta el borrador y «Restaurar» devuelve gratis todos los talentos no raíz.
- La pantalla de selección ofrece restaurar los perfiles, cofres, progreso, bots del lobby y desbloqueos iniciales del prototipo con confirmación; el guardado de idioma y ajustes es independiente y no se borra.
- El bucle cooperativo local trata al jugador controlado y a los bots como miembros de una misma party: `Systems/PartyLifecycle.gd` aplica `downed`/`critical`/`dead`, sangrado, reanimación, rescate de bots por IA y curación (local y remota); `Game.gd` conserva el input de vendas/interacción, la caída al vacío y los `@rpc` de petición; `GameEnemySystem.gd` ejecuta la IA de aliados. `RoomManager.gd` ofrece sesiones ENet sobre LAN/IP, anuncio/descubrimiento UDP, roster/readiness del lobby y transición compartida a misión. En el lobby online los bots del anfitrión ocupan slots de party y un peer entrante reemplaza primero un bot; Gameplay recibe perfiles de bots y réplicas visuales de peers. La partida online es autoritativa del anfitrión: enemigos, oleadas, estado de misión, salud/estados de la party, bots aliados e inventarios remotos se simulan o conservan allí y se replican a los clientes. `RoomManager.authoritative_inventories` mantiene el equipo, cofre y estado de objetos de cada peer durante toda la sesión, incluidos los cambios de escena; se limpia al desconectar o cerrar la sala. Los clientes envían solicitudes validadas de combate, defensa, consumibles, vendas, botín y redistribución del equipo. Los objetos del mundo/recogidas y orbes de salud aún no tienen autoridad de red; tampoco hay voz ni Steamworks. Ver «Sincronización de red» más abajo.
- `RoomManager.gd` recibe anuncios LAN por UDP en el puerto `24562` y aloja/acepta conexiones ENet en el puerto configurable (por defecto `24561`). La consulta de descubrimiento se envía al broadcast global y a un broadcast dirigido por cada subred privada local (`x.y.z.255`), para no depender solo de `255.255.255.255`. El descubrimiento depende de que el cortafuegos permita UDP en la LAN; conexiones fuera de la red local requieren compartir la IP pública y configurar la redirección del puerto ENet. El descubrimiento LAN no sustituye un directorio público ni el transporte P2P de Steam.
- `RoomManager.party_slots` conserva los cuatro puestos de party como jugadores, bots o slots abiertos/cerrados; `room_players` representa solo peers conectados. La unión toma primero un slot de bot y conserva la definición del bot para poder restaurar ese slot si el peer se desconecta antes de terminar la sesión.
- `RoomManager.authoritative_inventories` conserva las instancias `InventorySystem` de los peers en el anfitrión entre escenas de misión; `_on_peer_disconnected()` y `_leave_session()` eliminan el estado correspondiente.
- `MenuTheme.gd` aplica la fuente global a los controles existentes y a los que se añaden al árbol. Para procesar nodos nuevos de forma diferida conserva su `instance_id` y vuelve a resolverlo al ejecutarse; si el nodo ya fue liberado, no intenta acceder a una referencia inválida.
- El combate pasa por un resolver único: `Game.gd` construye un `DamageContext` (fuente, objetivo, bruto, tipo, dirección, tags), `DamageResolver` aplica bloqueo/parry y la resistencia (`daño × 10 / (10 + R)`), y `_apply_damage_result()` es el único punto que muta salud o energía. Jugador, bots aliados, enemigos y ataques remotos usan el mismo flujo. La cara del jugador sigue al ratón y el melee no fija objetivo: barre un cono (`attack_range` × `attack_arc`, hasta `max_targets` cuerpos, aliados incluidos); los ataques a distancia son fuego libre y resuelven el daño al impactar. Los tipos y sus reglas viven en `resources/combat/damage_types/*.tres`; armas, armaduras y escudos declaran `damage_type_id`, `protection` y `block_cost_factor`. El bloqueo consume energía por golpe y el fuego aplica ticks deterministas desde `StatusEffects.gd`.
- `Game.gd` sigue siendo el coordinador de nivel, pero delega en `GameDirector.gd`, `GameEnemySystem.gd`, `MissionFlow.gd`, `GameplayHUD.gd`, `GameVisuals.gd`, `GameCamera.gd`, `Combat/StatusEffects.gd`, `Combat/ActorEquipment.gd`, `Combat/ActorResources.gd` y `Systems/PartyLifecycle.gd`, `Systems/QuickInventory.gd` e `Items/WorldLoot.gd` y `Enemies/EnemyAttacks.gd` y `Combat/PlayerCombat.gd` y `Systems/PartySpawn.gd`; este último aplica daño a miembros, derribos, sangrado, muerte, reanimación, rescate de bots y curación, y el de botín la muerte de enemigos, los contenedores del mundo y sus intercambios.
- `GameDirector.gd` lee la presión del equipo, el estado del objetivo y la composición del mapa para decidir spawns, reglas por oleada y aparición de specials según el `GameModeDefinition` activo y la `DifficultyDefinition` seleccionada.
- `DifficultyDefinition.gd` (en `scripts/Campaign/Data/`) es el perfil compartido de dificultad (`easy`, `normal`, `advanced`, `expert`, `lunatic`) y hoy solo aporta presentación (`name_key`, `seal_count`); el futuro Director aplicará multiplicadores de salud, daño, presión y recompensa sobre la base del modo.
- `ExtrasCatalog.gd` valida y carga los metadatos de lore, galería y música desde `extras/catalog/catalog.json`; `GameState.gd` conserva los IDs descubiertos en `user://extras_unlocked.cfg`. El guardado actual es global a la instalación, no por personaje, y los eventos de mundo para descubrir contenido aún no están integrados.
- `GameVisuals.gd` crea y actualiza los elementos visuales del personaje: cuerpo, indicador de dirección, salud de aliados, cubo de color del arma y estado visual por frame del jugador (parry/bloqueo/guardia rota).
- `GameEnemySystem.gd` se encarga de generar hordas, elite/specials y agentes de tipos de enemigo, con roles como `grabber`, `tank`, `horde_puller` o `disruptor`.
- `DevConsole.gd` es un overlay de diagnóstico persistente que solo responde en builds de depuración (F1 o `` ` ``). `map` reutiliza el flujo de escena del anfitrión, `spawn`/`killall`/`heal` llaman a métodos de depuración de `Game.gd` y solo se permiten en el anfitrión o en modo local; `give` modifica el cofre local, que todavía no se sincroniza en red.

## Sincronización de red (estado actual)

La partida cooperativa es autoritativa del anfitrión. `RoomManager.gd` crea el servidor ENet y coordina el lobby; además conserva el inventario autoritativo de cada peer durante toda la sesión. El protocolo de gameplay vive en `Game.gd`, sobre la escena de nivel compartida (mismo nombre de raíz en todos los peers). Los clientes no simulan enemigos ni la IA de los aliados del anfitrión: aplican el estado replicado y envían peticiones validadas.

### Canales y RPC

| Flujo | RPC / función | Transporte | Autoridad |
| --- | --- | --- | --- |
| Transform de jugadores | `_submit_player_transform` → `_broadcast_player_transform` | no fiable | el cliente envía su posición; el anfitrión valida el emisor y retransmite |
| Instantánea de enemigos | `_send_enemy_snapshot` → `_sync_enemy_snapshot` | no fiable, por lotes | anfitrión |
| Estado de la party | `_send_party_state` → `_sync_party_state` | no fiable, por lotes | anfitrión |
| Estado de sesión/objetivo | `_send_session_state` → `_sync_session_state` | fiable | anfitrión |
| Golpe cuerpo a cuerpo | `_request_melee_swing` | fiable | el cliente pide; el anfitrión valida emisor y cadencia, y resuelve el cono con su propia simulación |
| Disparo a distancia | `_request_ranged_shot` | fiable | el cliente pide; el anfitrión simula el proyectil real y resuelve el daño al impactar |
| Efecto de ataque | `_sync_attack_visual` | no fiable | el anfitrión retransmite el golpe a los demás peers |
| Vuelo de proyectil | `_sync_projectile_visual` | no fiable | el anfitrión retransmite el proyectil; el tirador se excluye porque ya dibujó el suyo al disparar |
| Cadáver y botín | `_spawn_corpse_visual`, `_sync_container_contents`, `_remove_loot_container_visual`, `_request_loot_swap`, `_loot_swap_failed` | fiable | el anfitrión posee el cadáver; el cliente solo recibe los ids y pide el intercambio a una ranura |
| Arma del suelo | `_spawn_ground_weapon_visual`, `_sync_container_contents`, `_remove_loot_container_visual`, `_request_ground_weapon_swap`, `_loot_swap_failed` | fiable | el anfitrión posee el arma caída y resuelve el cambio automático contra su inventario autoritativo |
| Cura y reanimación | `_request_party_heal`, `_request_party_revive` | fiable | el cliente pide; el anfitrión valida alcance y estado |
| Caída al vacío del cliente | `_request_party_fall` | fiable | el cliente recoloca su cuerpo; el anfitrión decide el derribo |
| Cambio de escena | `_sync_session_scene` | fiable | solo el anfitrión |

- **Lotes por MTU:** las instantáneas se serializan como arrays compactos y se dividen en trozos de menos de `NETWORK_SNAPSHOT_CHUNK_BYTES` (1.000 bytes) medidos con `var_to_bytes`. Cada envío lleva `batch_id`, `chunk_index` y `chunk_count`; el receptor aplica los trozos recibidos y solo poda réplicas ausentes cuando ha llegado el lote completo. Un lote vacío también se envía para eliminar réplicas. Enemigos y party usan contadores de lote separados para que la pérdida de un lote de un canal no descarte el otro.
- **Enemigos:** el anfitrión asigna un `network_enemy_id` estable y replica el `enemy_id` (`goblin_melee`, `goblin_warrior`, `goblin_archer`, `boss`, `ritual_boss`), posición, salud, salud máxima y vivo/muerto. El cliente crea réplicas sin IA, interpola posición (posición exacta al aparecer o morir) y marca `boss_defeated` cuando corresponde. Los clientes no ejecutan `_start_wave`, la IA ni el fin de misión.
- **Party:** cada entrada es `[uid, nombre, salud_max, salud, caídas, flags, x, y, z, yaw, color]`, con `uid` = `peer:<id>` o `bot:<party_slot>` y flags 1/2/4 = derribado/crítico/muerto. El cliente aplica la salud y los estados a su propio jugador (sin ceder el movimiento), crea réplicas `NetworkBot_<slot>` de los bots del anfitrión y las poda cuando desaparecen. El HUD de party reconstruye sus filas y añade `[derribado]`, `[crítico]` o `[muerto]`.
- **Sesión:** oleada, total, bajas, objetivo alcanzado, textos de estado y victoria/derrota viajan de forma fiable al cambiar y se reenvían cada segundo. El fin de misión lo decide únicamente el anfitrión.
- **Peticiones de cliente:** `_request_melee_swing` y `_request_ranged_shot` validan al remitente, acotan el daño (0–250), limitan la cadencia por peer y acotan el alcance declarado (máximo 24 m más un margen de latencia). El anfitrión resuelve el cono melee con su propia simulación o simula el proyectil en la dirección pedida; después retransmite el efecto visual del golpe o del proyectil. También valida el alcance de curas/reanimaciones antes de aplicarlas. Una caída al vacío del cliente recoloca su cuerpo en local, pero el derribo lo decide el anfitrión.
- **Flujo de escena:** el anfitrión inicia la misión con `RoomManager._start_mission_on_peers` (`call_local`, fiable) y controla reintentar, siguiente misión y volver al lobby. Los botones equivalentes de un cliente no cambian la escena; «Volver al lobby» en un cliente abandona la sesión y vuelve al menú principal. Si se pierde al anfitrión, el cliente cierra la sesión, despausa el árbol y vuelve a `MainMenu`.
- **Paquetes tardíos:** los handlers comprueban `_network_api()`, `is_inside_tree()` y que la sesión siga activa antes de tocar estado; un nodo que ya abandonó la escena no procesa el paquete.
- **Pendiente:** inventario/equipo, objetos y recogidas, orbes de salud con autoridad, animación/cooldowns de combate, reconexión/late-join, voz de proximidad y Steamworks. `Game.gd` sigue concentrando estos RPC; si el protocolo crece, el siguiente paso es extraerlo a un módulo de red sin cambiar los canales.

La estructura de campaña separa giros globales de eventos locales y convierte cada misión en una secuencia de segmentos del nivel. La implementación actual de `CampaignDefinition` usa:

- `id`, `name_key`, `description_key`, `missions` (orden de los IDs de misión) y `completion_reward_gold` (oro que cobra el personaje jugable al cerrar la campaña). Nombre y descripción son claves de `translations/ui.csv`.
- `MissionDefinition` usa `id`, `name_key` y `scene`; la escena es la única referencia al nivel y el nombre visible sale de la clave.
- `DifficultyDefinition` (en `scripts/Campaign/Data/`) usa `id`, `name_key` y `seal_count`; los cinco perfiles viven en `resources/difficulties/`.

El destino de campaña sigue separando estas capas, todavía no implementadas (no preloadearlas):

- `LevelEventDefinition`: evento local reutilizable (Crescendo, Gauntlet, Scavenge/Search o Climax/Escape) con activador, fases, spawns, objetivo y condición de salida.
- `CampaignTwistDefinition`: modificador de gameplay de alcance de campaña; no define oleadas, búsqueda, puzles, parkour, climax ni rescates.
- `GameModeDefinition`: si la partida es `arena` o `versus` y sus reglas de equipo, objetivo y victoria.

Regla práctica: puzzles, parkour, climax, holdout, gauntlet y exploración son segmentos del nivel. Los “descansos” representan el cierre del nivel o la transición entre misiones; no son giros ni mecánicas de juego activas. La primera campaña no tendrá giro (`twist_id = none`). El mismo evento de nivel puede ejecutarse con o sin giro; ambas capas se pueden configurar independientemente.

La campaña y la misión ya son datos, no scripts hardcodeados por nombre de nivel. La ruta de misión se resuelve con `CampaignDefinition` y `MissionDefinition`, y el router comparte el mismo punto de entrada para cualquier campaña nueva.

La lógica de modos comparte el mismo director del juego: `GameDirector.gd` interpreta `GameModeDefinition`, `DirectorProfile` y `MatchRules` para decidir horda, presión, objetivos y aparición de enemigos especiales. El objetivo no cambia de un lado a otro del código; solo cambia la regla de victoria y la composición del grupo.

Como destino de diseño pendiente de implementación, cada campaña declara el roster que consulta el Director y todas sus misiones lo heredan completo; no hay una segunda lista de candidatos ni filtros por misión. Los jefes se excluyen del spawn dinámico. El Director puede añadir como máximo cuatro especiales activos: cuenta también los guionizados para ocupar cupo y medir presión, aunque el evento guionizado puede exceder ese máximo. El evento controla sus apariciones predefinidas (incluso visibles); el Director toma una decisión dinámica global (una aparición o ninguna) y busca una posición oculta para todos los jugadores y bots alrededor de cada miembro de la party. Sin una posición válida, reevalúa en el siguiente intervalo común. El Climax guionizado tiene fases no solapadas y espera a que el Tank de la fase actual deje de estar activo antes de avanzar.

El sistema de mods previsto mantiene el catálogo/carga en `scripts/Systems/Mods/` y la ventana de gestión en Settings. Al crear una sala, el servidor local del host carga sus mods de gameplay; el navegador muestra una etiqueta cuando esos mods cambian las reglas. Los cosméticos locales no se sincronizan ni activan la etiqueta. La dirección simple es que el host sea autoridad; si los clientes deberán instalar los mismos mods o recibir scripts/assets queda por definir. Consultar [docs/CONTENT_ARCHITECTURE.md](CONTENT_ARCHITECTURE.md) para las alternativas pendientes.

## Sistema de armas, mochila y intercambio

El flujo de armas sigue una separación clara entre dato, instancia y presentación:

- `ItemDefinition` (`.tres` bajo `resources/items/`) describe el objeto: id namespaced, clave de nombre, tipo (incluido `pouch`), slot, daño, velocidad, rango, peso, durabilidad máxima, precio, `damage_type_id`, `protection`, `block_cost_factor` y efecto opcional. Las faltiqueras declaran `slot_type = "belt"` y `pouch_category` (`bandage` o `potion_scroll`).
- `ItemInstance` guarda la copia real que el personaje tiene: referencia a la definición, durabilidad actual, munición y cantidad; las faltiqueras añaden `contained_item`, el consumible cargado, que se serializa de forma anidada. Al romperse, la instancia se destruye en el instante (`destroy_broken_items()`), liberando slots y cofre; nunca persiste un objeto roto. Nunca modifica la definición compartida.
- `ItemCatalog` resuelve ids (incluidos los alias de guardados antiguos) y crea instancias; `InventorySystem` valida capacidad, compatibilidad de slots y equipo. El cofre persistente se gestiona en el lobby y no se transporta durante la misión. El diseño acordado añade una mochila con capacidad de peso propia, que ocupa el lugar de una segunda arma: `I` accede a su contenido al llevarla; sin mochila, `I` muestra el equipo puesto y permite soltarlo. Las capacidades por mochila siguen pendientes.
- `ShopStock`, `StartingKit` y `CharacterPreset` eligen qué ids se venden, con qué equipo y consumibles empieza un perfil y qué raíz de talento lo define; los datos concretos siguen en cada `ItemDefinition`.
- `GameVisuals.gd` y el socket del personaje manipulan el mesh 3D del arma, sin tocar los stats del objeto.

El diseño acordado para la recogida es:

- Cada pickup representa una sola `ItemInstance`, tanto si procede de la muerte de un enemigo, de un drop manual, de un reemplazo o de un punto de suministro.
- Con la mochila seleccionada como objeto activo, solo se ofrece guardar el pickup; si excede el peso disponible, se muestra un aviso y se cancela. Llevar la mochila permite administrar su contenido con `I` incluso cuando no está activa.
- Sin la mochila activa, se ofrece reemplazar el objeto equipado compatible. El reemplazo es atómico: el nuevo objeto se equipa y el anterior aparece cerca de los pies del jugador conservando su estado, sujeto a la física normal. No se busca una ubicación segura ni se cancela por un sitio peligroso; si cae al vacío, se pierde por decisión del jugador.
- El jugador puede soltar voluntariamente equipo y consumibles; cualquier miembro puede recogerlos. Al soltar un consumible sale el contenido de la faltiquera, no la faltiquera. Los objetos persisten hasta recogerlos o acabar la misión.
- Al romperse, un objeto se destruye de inmediato; no conserva una instancia rota ni puede repararse después. Ya implementada en `InventorySystem.destroy_item()`/`destroy_broken_items()`, con barrido al cargar guardados.
- Al terminar la campaña, los objetos normales que conserve el jugador siguen con él; no se transfieren automáticamente al cofre. El traslado al almacenamiento del lobby es manual. Los objetos requeridos para secciones concretas de nivel se identifican mediante validación de datos de campaña/nivel, no con un tipo distinto de objeto; se eliminan al usarlos o al cerrar la campaña (victoria, derrota o abandono) si quedan sin usar.

La regla de slots debe quedar explícita:

- `back_slot`: mochila/cargamento de espalda, ocupa el slot de arma 1 físico del personaje.
- `weapon_slot_2`: arma activa disponible para cambiar al apuntar e intercambiar.
- `weapon_slot_1` solo puede alojar una arma si no hay mochila equipada; la mochila se considera una pieza de equipo que ocupa esa ranura corporal.

La implementación actual de botín reparte el equipo del enemigo entre dos contenedores del mundo, `EnemyCorpse` y `GroundWeapon`: toda arma o escudo cae siempre al suelo como `GroundWeapon`, y el cadáver conserva solo la ropa y el equipo (cuerpo, cabeza) que lleva ese tipo de goblin. Ambos comparten `loot_id`, `display_ids` y el grupo `loot_containers`. Mantener `E` sobre un `GroundWeapon` hace el cambio automático: el arma va a la mano principal del set activo y el escudo a la secundaria (así no reemplaza el arma principal); lo sustituido queda en el mismo montón y, si el objeto ocupaba dos ranuras, el segundo objeto retirado va a otro montón al lado. Mantener `E` sobre un `EnemyCorpse` abre el menú de equipo con su botín (pausa el árbol solo en un jugador); el jugador arrastra una pieza a una ranura compatible y el anfitrión la coloca con `InventorySystem.replace_in_slot()`, devolviendo al cadáver lo que ocupaba la ranura. Nada entra al cofre en misión (el cofre solo se administra en el lobby) y un contenedor vacío desaparece. El contrato final aprobado es distinto: al morir el enemigo, cada instancia intacta de equipo equipado pasa a un pickup del mundo, cada instancia de varios slots aparece una sola vez y el cadáver desaparece. El anfitrión controla el estado compartido de los pickups, drops, intercambios y recogidas; los inventarios personales siguen separados y el cofre no se comparte.

Los mapas declaran puntos de suministro tipados para armas, munición y consumibles. El Director decide qué objeto aparece o si deja el punto vacío, reevaluando solo los puntos no visibles. La visibilidad requiere alcance visual y línea de visión de cualquier miembro de la party, bots incluidos; al hacerse visible, la selección queda bloqueada. El Director usa un intervalo común para todas sus decisiones periódicas (presión, hordas, especiales y suministros). El intervalo y la política concreta de selección están pendientes. El flujo compartido de botín del mundo ya cubre `EnemyCorpse` y `GroundWeapon` mediante el grupo `loot_containers`; los puntos de suministro, los drops manuales de jugadores y la sustitución del cadáver por pickups individuales siguen pendientes, así que no crear un catálogo paralelo de objetos del mundo.

## Dónde va el código

| Si el cambio… | Ubicación | Ejemplos actuales |
| --- | --- | --- |
| Guarda estado global de sesión o sirve a varios dominios | `scripts/Core/` | `GameState.gd`, `CharacterManager.gd`, `AudioManager.gd` |
| Implementa una pantalla o paso de campaña | `scripts/Campaign/` | `Lobby.gd`, `MissionsBoard.gd`, `TeamManager.gd`, `CampaignCatalog.gd`, `CampaignRouter.gd` |
| Define datos de la campaña o la misión | `scripts/Campaign/Data/` | `CampaignDefinition.gd`, `MissionDefinition.gd` |
| Define datos o flujo del personaje | `scripts/Character/` | `CharacterData.gd`, `CharacterCreation.gd`, `CharacterSelect.gd`, `CharacterSheet.gd` |
| Coordina partida, combate y flujo de nivel | `scripts/Gameplay/Game.gd` | `_ready()`, `_process()`, `_handle_player_input()`, `_start_wave()` |
| Define el modo activo y las reglas de victoria | `scripts/Gameplay/Director/` | `GameModeDefinition.gd`, `DirectorProfile.gd`, `MatchRules.gd` |
| Lee presión, amenaza, rutas y composición del equipo | `scripts/Gameplay/Director/GameDirector.gd` | `evaluate_pressure()`, `choose_enemy_mix()`, `trigger_special()`, `update_spawn_budget()` |
| Gestiona enemigos, spawns y IA | `scripts/Gameplay/Enemies/` | `GameEnemySystem.gd`, `EnemyAttacks.gd`, `EnemySenses.gd`, `EnemySpecialRole.gd` |
| Botín del mundo: cadáver (menú) y arma caída (cambio automático) | `scripts/Gameplay/Items/WorldLoot.gd`, `scripts/Gameplay/Enemies/EnemyCorpse.gd`, `scripts/Gameplay/Items/GroundWeapon.gd`, `scripts/Gameplay/Game.gd`, `scripts/Systems/Inventory.gd` | `kill_enemy()`, `swap_into_slot()`, `swap_ground_weapon()`, `find_container()`; `Game.gd`: `_request_ground_weapon_swap()`, `_request_loot_swap()`, `_pick_loot()`, `setup_gameplay_overlay()` |
| Reglas de ranuras e intercambio atómico | `scripts/Systems/InventorySystem.gd` | `can_replace()`, `replace_in_slot()`, `can_equip()`, `equip_item()` |
| Arquitectura final pendiente: crea, valida y recoge objetos del mundo | Responsabilidad compartida: `GameEnemySystem.gd` para drops de enemigos, `GameDirector.gd` para suministros, coordinación de nivel para drops/recogidas; no se ha fijado un script nuevo | Una única instancia y flujo compartido; autoridad del host en red |
| Define un tipo de enemigo y lo resuelve por id | `scripts/Gameplay/Enemies/` y `resources/enemies/` | `EnemyDefinition.gd`, `EnemyCatalog.gd`, `goblin_melee.tres`, `goblin_warrior.tres`, `goblin_archer.tres`, `goblin_trained_wolf.tres` |
| Decide qué enemigo ve u oye a cada jugador y deriva su estado de consciencia | `scripts/Gameplay/Enemies/EnemySenses.gd`, `scripts/Gameplay/Systems/NoiseSystem.gd` | `perceive()`, `can_see()`, `can_hear()`, `emit()`, `consume()` |
| Gestiona el HUD y los paneles de misión (incluida la barra de habilidades R/F/V/T) | `scenes/Gameplay/HUD/`, `scripts/Gameplay/HUD/` | `GameplayHUD.tscn`, `GameplayHUD.gd` |
| Gestiona objetivos y reglas por misión | `scripts/Gameplay/Missions/` | `MissionFlow.gd`, `LevelEventDefinition.gd`, `CampaignTwistDefinition.gd` |
| Aplica el ciclo de caída de la party (daño, derribo, sangrado, muerte, reanimación, rescate, curación) | `scripts/Gameplay/Systems/` | `PartyLifecycle.gd` |
| Gestiona el inventario rápido (categorías 1-4, rueda y uso de consumibles) | `scripts/Gameplay/Systems/` | `QuickInventory.gd` |
| Es comportamiento visual/físico auxiliar | `scripts/Gameplay/Systems/` | `GameVisuals.gd`, `GameCamera.gd`, `GameWallOcclusion.gd`, `GameHealthOrbs.gd`, `NoiseSystem.gd` |
| Resuelve daño, estados, equipo, recursos y defensa compartidos entre actores | `scripts/Gameplay/Combat/` | `DamageResolver.gd`, `PlayerCombat.gd`, `StatusEffects.gd`, `ActorEquipment.gd`, `ActorResources.gd`; `StatusEffectController.gd`, `ActorReactionController.gd`, `AbilityExecutor.gd`, `TalentController.gd` siguen pendientes |
| Es una regla exclusiva de un nivel | Script de ese nivel en `scripts/Gameplay/` | `BastionLevel.gd`, `GharokLevel.gd`, `TempleLevel.gd` |
| Define campañas, misiones y eventos reutilizables | `scripts/Campaign/Data/` | `CampaignDefinition.gd`, `MissionDefinition.gd`, `LevelEventDefinition.gd`, `CampaignTwistDefinition.gd` |
| Define datos inmutables, instancias, efectos y catálogo de objetos | `scripts/Systems/Items/` | `ItemDefinition.gd`, `ItemInstance.gd`, `ItemEffect.gd`, `ItemCatalog.gd`, `StartingKit.gd` |
| Define el daño, la resistencia y el bloqueo | `scripts/Gameplay/Combat/` y `resources/combat/` | `DamageResolver.gd`, `ActorCombatProfile.gd`, `slashing.tres`, `fire.tres` |
| Implementa un hazard de fuego reutilizable; solo simula en el anfitrión/local vía `Game.simulates_hazards()` | `scripts/Gameplay/Systems/FireHazard.gd` | `damage_per_tick`, `tick_interval`, `linger_duration` |
| Define talentos, ramas y reglas de desbloqueo | `scripts/Systems/Talents/` | `TalentDefinition.gd`, `TalentTreeDefinition.gd`, `TalentCatalog.gd` |
| Dibuja y edita el árbol de talentos | `scripts/UI/TalentTreeView.gd` | `setup()`, `respec()`, `_on_node_pressed()`, `_on_node_gui_input()` |
| Implementa la pantalla y el surtido de la tienda | `scripts/Systems/Shop/` | `Shop.gd`, `ShopStock.gd` |
| Es lógica compartida del inventario y sus widgets | `scripts/Systems/InventorySystem.gd`, `scripts/Systems/Inventory/` | `InventorySystem.gd`, `InventoryItemIcon.gd`, `InventorySlotControl.gd` |
| Convierte y presenta monedas | `scripts/Systems/CurrencySystem.gd` | `add_coins()`, `normalize()`, `can_afford()`, `spend()` |
| Es un control genérico, reutilizable y sin reglas de dominio | `scripts/UI/` | `InventoryDropArea.gd`, `RpgScreenStyle.gd` |
| Define contenido editable de objetos, kits, presets, talentos o surtido | `resources/items/`, `resources/characters/`, `resources/talents/`, `resources/shop/` | `weapon_sword_short.tres`, `pouch_bandage.tres`, `default_kit.tres`, `aelrin.tres`, `arcano_raiz.tres`, `bastion_stock.tres` |
| Es el árbol, layout, geometría fija o punto de entrada de una escena | `scenes/<dominio>/` | `PlayerSpawn`, `Floor`, `GharokFinalRoom`, `GoalMarker`, `RitualBase` |

**Reglas prácticas**

- Mantener la geometría estática, los `Marker3D` y la composición visual fija en `.tscn`; el script consulta esos nodos por nombre. No reconstruir en GDScript una pared, plataforma o spawn que ya pertenece a la escena.
- Los prefabs reutilizables viven en `scenes/Gameplay/` (`Actors/PartyActor.tscn`, `Actors/EquipmentVisuals.tscn`, `Actors/EquipmentPiece.tscn`, `Actors/EquipmentAnchor.tscn`, `Actors/AttackColorCube.tscn`, `Enemies/EnemyActor.tscn`, `Enemies/EnemyQuadruped.tscn`, `Enemies/BossActor.tscn`, `Enemies/EnemyCorpse.tscn`, `Items/GroundWeapon.tscn`, `HUD/HitIndicator.tscn`, `Systems/FireHazard.tscn`, `Systems/HealthOrb.tscn`, `Combat/Projectile.tscn`); el runtime solo los instancia, les pasa datos y ajusta color o escala. Los grupos que identifican esos objetos se declaran en el `.tscn`, no en `_ready()`.
- Las filas y tarjetas que se repiten en una pantalla también son prefabs: `scenes/Multiplayer/RoomRow.tscn`, `scenes/Settings/ControlRow.tscn`, `scenes/Character/CharacterSlotCard.tscn`, `scenes/Character/AppearanceRow.tscn`, `scenes/Campaign/PartySlotCard.tscn`, `scenes/Campaign/CampaignCard.tscn`, `scenes/Campaign/DifficultyEntry.tscn`, `scenes/Gameplay/Items/PouchRow.tscn`, `scenes/Gameplay/HUD/PartyHudRow.tscn` y `scenes/Gameplay/ShopRow.tscn`. El `.tscn` fija la estructura (nodos, tamaños, alineaciones y estilos) y el script que las instancia rellena textos, alterna visibilidad y conecta las señales con argumentos, buscando los nodos por nombre. Las ranuras y los iconos de objeto siguen dibujándose en código porque son controles con `_draw()`.
- `Game.gd` coordina sistemas y estado de partida, pero debe delegar comportamiento específico a los módulos propios de dominio.
- El `GameDirector.gd` no debe conocer detalles de cada arma, sino solo la presión, el control del objetivo, la composición de enemigos y la fase actual del nivel. La lógica de decisiones de ataque y horda vive en el Director; la lógica de ataque de cada unidad vive en el enemigo o en la IA.
- Un sistema auxiliar debe tener una responsabilidad clara y una API pública pequeña. Ponerlo junto al dominio que lo usa; no crear carpetas genéricas como `Utils` sin un dueño concreto.
- Mantener las reglas exclusivas de una misión en su script de nivel o en `MissionFlow.gd` cuando corresponda; no mezclar lógica de campaña con lógica de combate.
- Los estilos base de la interfaz viven en `resources/ui/DungeonsTheme.tres` y se aplican desde `project.godot`; `scripts/UI/RpgScreenStyle.gd` añade las variantes de las pantallas RPG. No duplicar `StyleBox` en escenas ni en scripts nuevos: los paneles de la ficha y del inventario aplican `panel_style()` en `_ready()` y sus botones de navegación, `style_nav_button()`.
- Cada pantalla asigna foco inicial a su control principal (`grab_focus()`) y maneja `ui_cancel` para volver atrás.
- Las conexiones estáticas de una pantalla van como `[connection]` en su `.tscn` (`pressed`, `item_selected`, `value_changed`, `text_changed`, `text_submitted`); el script no las repite en `_ready()`. Quedan en código las que dependen de autoloads (`LocalizationManager.language_changed`, `RoomManager`), de nodos creados en runtime o de argumentos (`bind`/lambdas). Como la conexión de escena existe antes de `_ready()`, inicializar valores con `set_value_no_signal()`, `set_pressed_no_signal()` o `set_block_signals()` para no disparar el handler.
- Los archivos `.uid` son metadatos de Godot: no editarlos manualmente ni usarlos para documentar lógica.
- Al mover o renombrar scripts, actualizar referencias `preload`, `extends`, recursos en `.tscn` y esta guía en el mismo cambio.
- Los modos `arena` y `versus` comparten la base del mismo flujo del juego; solo cambian `GameModeDefinition`, `DirectorProfile`, objetivos y `MatchRules`.

## Estado real del refactor

El refactor ya ha dejado implantadas varias extracciones clave:

- La campaña se carga desde recursos y avanza con `CampaignRouter.gd`.
- El flujo de objetivos por misión, el fin de misión (victoria/derrota, jefes, resultado) y la recompensa de campaña viven en `MissionFlow.gd`; `Game.gd` conserva envoltorios para subclases y consumidores externos.
- Los estados temporales (fuego, buffs, ralentización/congelación) viven en `Combat/StatusEffects.gd`, el equipo/defensa del actor en `Combat/ActorEquipment.gd` y la regeneración de recursos y efectos de consumibles en `Combat/ActorResources.gd`; `Game.gd` mantiene las variables de recurso del jugador y `apply_on_fire()` como envoltorio para `FireHazard.gd`.
- `GameCamera.gd` incluye la cámara de muerte y el ciclado de espectado además del seguimiento normal.
- La IA y spawns de enemigos están encapsulados en `GameEnemySystem.gd`.
- Los sentidos son por enemigo (`EnemySenses.gd`) y el ruido del grupo se emite a una cola por tick (`NoiseSystem.gd`); `GameEnemySystem` deriva el estado `oculto`/`encontrado`/`buscado` de cada jugador a partir de cuántos enemigos vivos lo conocen.
- Los tipos de enemigo son data-driven: `EnemyCatalog.gd` indexa los `EnemyDefinition` de `resources/enemies/` y `spawn_enemy()` pide un id; niveles, consola y red usan ese id.
- El Lobo especial (`goblin_trained_wolf`) declara su pounce en `resources/enemies/abilities/`; la IA coop usa `try_start_pounce()` y la ejecución compartida gestiona salto, agarre, daño gradual e interrupción. El empujón se configura por arma/escudo en `ItemDefinition`; el modo versus y el Director dinámico siguen pendientes.
- El HUD de partida vive en `scenes/Gameplay/HUD/GameplayHUD.tscn`; `GameplayHUD.gd` solo conecta botones, rellena textos y barras, y reconstruye las filas de party.
- El visual de arma/cubo en jugador y enemigos se recrea con `GameVisuals.gd` y el sistema de enemigos, evitando que desaparezca durante la actualización visual.
- El catálogo de objetos es data-driven: `ItemCatalog.gd` indexa los `ItemDefinition` de `resources/items/`, `InventorySystem`/`Shop`/`Game.gd` consumen `ItemInstance` y los kits, presets y surtido viven en `.tres`.
- El catálogo de talentos sigue el mismo patrón: `TalentCatalog.gd` indexa `TalentDefinition` y `TalentTreeDefinition` de `resources/talents/`, y `CharacterData`/`TalentTreeView.gd`/`CharacterSheet.gd`/`Game.gd` consumen sus bonus; añadir contenido no requiere un `match` por id.
- El protocolo de red (transform de jugadores, instantáneas de enemigos y party, estado de sesión, peticiones de cliente y cambio de escena) sigue dentro de `Game.gd`. Es la principal deuda de extracción del coordinador: si crece, mover esos RPC a un módulo de red manteniendo los mismos canales y lotes.

Todavía no está todo migrado a una arquitectura totalmente limpia: `Game.gd` sigue manejando parte del ciclo de juego y decide cuándo instanciar los prefabs de party, enemigos y objetos del mundo. El HUD, la geometría fija de los niveles y los prefabs de actores, enemigos, jefes y objetos ya viven en escenas; `GameEnemySystem` solo instancia, aplica tamaño/color y metadatos. La intención es mantener la estructura modular ya aplicada y seguir reduciendo la dependencia directa de `Game.gd` sin romper el flujo de prototipo.

## Índice de funciones

El índice apunta a los puntos de entrada y a los sitios donde normalmente se implementan cambios. Para métodos secundarios, buscar por el nombre indicado en el archivo enlazado.

| Funcionalidad | Archivo y funciones principales |
| --- | --- |
| Carga y selección de campañas/misiones | [`CampaignCatalog.gd`](../scripts/Campaign/CampaignCatalog.gd), [`CampaignRouter.gd`](../scripts/Campaign/CampaignRouter.gd): `get_campaigns()`, `get_missions()`, `get_mission()`, `start_campaign()`, `advance_to_next_mission()` |
| Estado y persistencia de campaña | [`GameState.gd`](../scripts/Core/GameState.gd): `save_game_progress()`, `restore_initial_game_data()`, `campaign_missions_completed` |
| Recompensa de cierre de campaña | [`CampaignDefinition.gd`](../scripts/Campaign/Data/CampaignDefinition.gd): `completion_reward_gold`; [`CampaignRouter.gd`](../scripts/Campaign/CampaignRouter.gd): `record_mission_victory()`; [`MissionFlow.gd`](../scripts/Gameplay/Missions/MissionFlow.gd): `grant_campaign_reward()`; [`MissionsBoard.gd`](../scripts/Campaign/MissionsBoard.gd): `_refresh_detail()` |
| Ajustes persistentes (audio, gráficos, controles) y bots del lobby | [`GameState.gd`](../scripts/Core/GameState.gd): `save_settings()`, `_load_settings()`, `get_lobby_bot_source()`, `set_lobby_bot_source()`, `is_lobby_slot_closed()`, `set_lobby_slot_closed()`, `reset_lobby_slots()`; [`AudioManager.gd`](../scripts/Core/AudioManager.gd): `ensure_buses()`, `apply_saved_volumes()`; [`GraphicsSettings.gd`](../scripts/Menu/GraphicsSettings.gd): `apply_saved_settings()` |
| Perfiles persistidos | [`CharacterManager.gd`](../scripts/Core/CharacterManager.gd): `save_now()`, `restore_initial_data()` |
| Selección y persistencia de dificultad | [`DifficultyCatalog.gd`](../scripts/Campaign/DifficultyCatalog.gd), [`MissionsBoard.gd`](../scripts/Campaign/MissionsBoard.gd): `get_difficulties()`, `normalize_id()`, `_select_difficulty()` |
| Selección, aplicación y persistencia del idioma | `scripts/Core/LocalizationManager.gd`: `set_language_name()`, `set_locale()`, `get_language_names()` |
| Aplicación de la fuente común a la UI | [`MenuTheme.gd`](../scripts/Menu/MenuTheme.gd): `_on_node_added()`, `_apply_font_to_added_node()`, `_apply_font_to_tree()` |
| Perfil de dificultad y progresión de tensión | [`DifficultyDefinition.gd`](../scripts/Campaign/Data/DifficultyDefinition.gd): `seal_count`; el futuro Director añadirá `enemy_health_multiplier`, `enemy_damage_multiplier`, `special_spawn_chance`, `reward_multiplier` |
| Extras desbloqueables | [`ExtrasCatalog.gd`](../scripts/Systems/Extras/ExtrasCatalog.gd): `load_catalog()`, `get_entries()`, `get_entry_by_source_path()`; [`GameState.gd`](../scripts/Core/GameState.gd): `unlock_extra()`, `is_extra_unlocked()`; [`AudioManager.gd`](../scripts/Core/AudioManager.gd) desbloquea pistas al reproducirlas por primera vez |
| Inicialización, loop y coordinación general | [`Game.gd`](../scripts/Gameplay/Game.gd): `_ready()`, `_process()`, `_handle_player_input()`, `_check_mission_end()` |
| IA, spawn y composición de enemigos | [`GameEnemySystem.gd`](../scripts/Gameplay/Enemies/GameEnemySystem.gd): `spawn_enemy()`, `spawn_final_boss()`, `handle_enemy_ai()` |
| Tipos de enemigo, habilidades, catálogo y equipo por id | [`EnemyDefinition.gd`](../scripts/Gameplay/Enemies/EnemyDefinition.gd), [`EnemyPounceProfile.gd`](../scripts/Gameplay/Enemies/EnemyPounceProfile.gd), [`EnemyEquipmentProfile.gd`](../scripts/Gameplay/Enemies/EnemyEquipmentProfile.gd), [`EnemyCatalog.gd`](../scripts/Gameplay/Enemies/EnemyCatalog.gd): `validate()`, `to_slot_definitions()`, `get_definition()`, `get_enemy_ids()` |
| Sentidos por enemigo, ruido y estado de consciencia por jugador | [`EnemySenses.gd`](../scripts/Gameplay/Enemies/EnemySenses.gd): `perceive()`, `can_see()`, `can_hear()`; [`NoiseSystem.gd`](../scripts/Gameplay/Systems/NoiseSystem.gd): `emit()`, `consume()`; [`GameEnemySystem.gd`](../scripts/Gameplay/Enemies/GameEnemySystem.gd): `_update_enemy_knowledge()`, `get_actor_awareness()`, `describe_awareness()`; [`NoiseSystem.gd`](../scripts/Gameplay/Systems/NoiseSystem.gd): `emit_party_noise()`, `actor_armor_weight()` |
| Objetivos, fin de misión y resultado | [`MissionFlow.gd`](../scripts/Gameplay/Missions/MissionFlow.gd): `update_objective()`, `is_mission_complete()`, `check_mission_end()`, `end_mission_in_defeat()`, `mark_boss_defeated()`, `result_message()`, `grant_campaign_reward()`, `on_return_to_lobby()`, `on_next_mission_pressed()`, `on_retry_pressed()`, `change_session_scene()` |
| Estados temporales y equipo/defensa del actor | [`StatusEffects.gd`](../scripts/Gameplay/Combat/StatusEffects.gd): `apply_on_fire()`, `update_all()`, `update_temporary_buffs()`; [`ActorEquipment.gd`](../scripts/Gameplay/Combat/ActorEquipment.gd): `get_actor_combat_profile()`, `build_actor_defense()`, `degrade_actor_equipment()`; [`ActorResources.gd`](../scripts/Gameplay/Combat/ActorResources.gd): `update_player()`, `update_actor()`, `notify_spent()`, `apply_consumable_effect()` |
| HUD de partida y result panel | [`GameplayHUD.tscn`](../scenes/Gameplay/HUD/GameplayHUD.tscn), [`GameplayHUD.gd`](../scripts/Gameplay/HUD/GameplayHUD.gd): nodos `%ObjectiveLabel`, `%PartyPanel`, `%QuickPanel`, `%PauseOverlay`; `setup()`, `refresh()`, `show_result()` |
| Apariencia de actores y color de arma | [`GameVisuals.gd`](../scripts/Gameplay/Systems/GameVisuals.gd): `update_weapon_visual()`, `update_combatant_attack_visual()`, `update_player_equipment_visuals()`, `set_body_color()`, `update_player_visual_state()`, `update_player_weapon_visual()`, `update_ally_health_bar()` |
| Cámara, cámara de muerte, orbes y oclusión | [`GameCamera.gd`](../scripts/Gameplay/Systems/GameCamera.gd): `follow()`, `start_death_camera()`, `handle_death_cam_input()`; [`GameHealthOrbs.gd`](../scripts/Gameplay/Systems/GameHealthOrbs.gd), [`GameWallOcclusion.gd`](../scripts/Gameplay/Systems/GameWallOcclusion.gd) |
| Caída, rescate, vendas y estados de party | [`PartyLifecycle.gd`](../scripts/Gameplay/Systems/PartyLifecycle.gd): `apply_damage()`, `down_member()`, `kill_member()`, `update_bleed()`, `is_wiped()`, `revive_member()`, `try_bot_rescue()`, `apply_heal()`; [`Game.gd`](../scripts/Gameplay/Game.gd): `_handle_bandage_input()`, `_handle_interaction_input()`, `_handle_void_fall()`, `_request_bandage_use()`, `_request_party_revive()`, `_request_party_fall()`; [`GameEnemySystem.gd`](../scripts/Gameplay/Enemies/GameEnemySystem.gd): `handle_allied_ai()`; [`GameHealthOrbs.gd`](../scripts/Gameplay/Systems/GameHealthOrbs.gd): `process_pickups()` |
| Sincronización de red (autoridad del anfitrión) | [`Game.gd`](../scripts/Gameplay/Game.gd): `@rpc` de petición/difusión y guardias (`_request_inventory_snapshot()`, `_receive_inventory_snapshot()`, `_request_melee_swing()`, `_request_ranged_shot()`, `_request_player_push()`, `_request_player_parry()`, `_request_consumable_use()`, `_request_bandage_use()`, `_request_loot_swap()`, `_sync_party_state()`, `_sync_enemy_snapshot()`, `_sync_session_state()`); [`PartySync.gd`](../scripts/Gameplay/Systems/PartySync.gd): `send_party_state()`, `receive_party_chunk()`, `apply_state_entry()`; [`EnemySync.gd`](../scripts/Gameplay/Systems/EnemySync.gd): `send_enemy_snapshot()`, `receive_snapshot_chunk()`, `send_session_state()`, `apply_session_state()`; [`InventorySync.gd`](../scripts/Gameplay/Systems/InventorySync.gd): `handle_snapshot_chunk()`, `accept_remote_inventory_snapshot()`, `send_authoritative_inventory()`; [`RemotePlayers.gd`](../scripts/Gameplay/Systems/RemotePlayers.gd): `update_network_player_sync()`, `validated_attack_sender()`, `resolve_remote_player_attack()`, `apply_remote_player_transform()`; [`RoomManager.gd`](../scripts/Multiplayer/RoomManager.gd): `create_room()`, `discover_lan()`, `join_room()`, `start_mission()`, `set_authoritative_inventory()`, `get_authoritative_inventory()`, `_start_mission_on_peers()` |
| Lobby, selección de equipo, campaña y misión | [`Lobby.gd`](../scripts/Campaign/Lobby.gd), [`MissionsBoard.gd`](../scripts/Campaign/MissionsBoard.gd), [`DifficultySeal.gd`](../scripts/UI/DifficultySeal.gd) |
| Creación/selección/datos de personaje | [`CharacterCreation.gd`](../scripts/Character/CharacterCreation.gd), [`CharacterSelect.gd`](../scripts/Character/CharacterSelect.gd), [`CharacterData.gd`](../scripts/Character/CharacterData.gd) |
| Árbol de talentos, desbloqueo y respec | [`TalentTreeView.gd`](../scripts/UI/TalentTreeView.gd), [`TalentCatalog.gd`](../scripts/Systems/Talents/TalentCatalog.gd), [`CharacterSheet.gd`](../scripts/Character/CharacterSheet.gd), [`CharacterCreation.gd`](../scripts/Character/CharacterCreation.gd), [`CharacterData.gd`](../scripts/Character/CharacterData.gd): `setup()`, `respec()`, `unlock_talent()`, `refund_talent()`, `effective_stats()`, `get_bonuses()` |
| Inventario, equipo y objetos | [`Inventory.gd`](../scripts/Systems/Inventory.gd), [`InventorySystem.gd`](../scripts/Systems/InventorySystem.gd), [`InventoryController.gd`](../scripts/Systems/InventoryController.gd), [`ItemCatalog.gd`](../scripts/Systems/Items/ItemCatalog.gd), [`ItemDefinition.gd`](../scripts/Systems/Items/ItemDefinition.gd), [`ItemInstance.gd`](../scripts/Systems/Items/ItemInstance.gd) |
| Tienda y surtido | [`Shop.gd`](../scripts/Systems/Shop/Shop.gd), [`ShopStock.gd`](../scripts/Systems/Shop/ShopStock.gd), [`bastion_stock.tres`](../resources/shop/bastion_stock.tres) |
| Consola de desarrollo | [`DevConsole.gd`](../scripts/Systems/DevConsole.gd): `_on_command_submitted()`, `_command_map()`, `_command_give()`, `_command_spawn()`; [`DebugCommands.tscn`](../scenes/Gameplay/Systems/DebugCommands.tscn): `spawn_enemy()`, `kill_all_enemies()`, `heal_party()`, `awareness_summary()`; [`Game.gd`](../scripts/Gameplay/Game.gd): `debug_spawn_enemy()`, `debug_kill_all_enemies()`, `debug_heal_party()` (envoltorios) |
| Menú y ajustes | [`MainMenu.gd`](../scripts/Menu/MainMenu.gd), [`Settings.gd`](../scripts/Menu/Settings.gd), [`ControlsSettings.gd`](../scripts/Menu/ControlsSettings.gd) |
| Administración y validación de mods | `scripts/Systems/Mods/`, `scenes/Settings/ModsManager.tscn`: propuesta pendiente para manifiestos, activación/desactivación y compatibilidad online |
| Salas multijugador LAN/IP (ENet y descubrimiento UDP) | [`RoomManager.gd`](../scripts/Multiplayer/RoomManager.gd): `create_room()`, `discover_lan()`, `join_room()`, `start_mission()`; [`RoomBrowser.gd`](../scripts/Multiplayer/RoomBrowser.gd), [`RoomCreation.gd`](../scripts/Multiplayer/RoomCreation.gd) |

## Escenas

Las escenas se agrupan por el flujo que presentan y suelen compartir nombre con su script controlador. La escena define nodos, layout, geometría fija, marcadores y las conexiones estáticas de sus controles (`[connection]`); el script ejecuta las reglas, rellena textos y construye solo las filas dinámicas.

Para Gameplay, consultar `scenes/Gameplay/Game.tscn` (esqueleto mínimo sin geometría: entorno, luz, cámara, `PlayerSpawn` y `Label3D`; la arena de prueba jugable es `BastionLevel.tscn`), `BastionLevel.tscn`, `GharokLevel.tscn`, `TempleLevel.tscn` y las cuatro escenas de `scenes/Gameplay/GoblinForest/`. Los puntos de aparición se llaman `PlayerSpawn`; objetivos de nivel como `GharokFinalRoom` y `RitualBase` se consultan desde los scripts de misión. `scenes/Systems/DevConsole.tscn` es el overlay de la consola de desarrollo que se instancia como autoload. `scenes/Character/CharacterSheet.tscn` contiene todo el chrome de la ficha (retrato, información, talentos, acciones y navegación) y el nodo `TalentTreeView`; el script solo rellena datos y `TalentTreeView.gd` construye los nodos de talento. El personaje seleccionado se lee de `GameState`, no se pasa por la escena. `scenes/Gameplay/Inventory.tscn` hace lo mismo con el equipo y el cofre: preview, tres scrolls de ranuras, mensajes, oro y navegación viven en la escena, y el script genera las ranuras y los objetos. `scenes/Gameplay/Shop.tscn` repite el modelo: los dos paneles con sus scrolls, las pestañas de categoría, el oro, los tres botones de navegación y el mensaje están en la escena, y `Shop.gd` solo rellena las filas del surtido y del cofre. El árbol completo se construye con `TalentTreeView.gd` solo en la ficha (las tres ramas del arquetipo visibles); la creación lista únicamente las raíces de cada rama como talentos iniciales y previsualiza el personaje en 3D provisional (`PartyActor` + `GameVisuals`) a la izquierda.

## Cambios a esta guía

Actualizar esta página cuando cambie una responsabilidad de carpeta, se extraiga un sistema, se renombre una escena/script o se añada un autoload. Mantener el índice centrado en funciones de entrada y propietarios de comportamiento, no en enumerar cada método privado.
