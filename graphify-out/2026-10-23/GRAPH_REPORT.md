# Graph Report - Dungeons  (2026-10-23)

## Corpus Check
- cluster-only mode - file stats not available

## Summary
- 1003 nodes · 2155 edges · 50 communities (46 shown, 4 thin omitted)
- Extraction: 86% EXTRACTED · 14% INFERRED · 0% AMBIGUOUS · INFERRED: 298 edges (avg confidence: 0.84)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Núcleo de Game.gd
- Reglas de arquitectura
- Salas multijugador
- Community 6
- Audio y controles
- Community 5
- Creación de personaje
- Interfaz de inventario
- Community 8
- Campaña y misiones
- Gestión de personajes
- Interfaz de inventario
- HUD de juego
- Salas multijugador
- Núcleo de Game.gd
- Localización y fuentes
- Community 9
- Community 7
- Community 6
- Menú principal
- Interfaz de inventario
- Ajustes gráficos
- Community 9
- _handle_bandage_input
- ItemEffect.gd
- _ready
- Project Guidance (AGENTS.md)
- Content Architecture Guide
- _sync_network_party_players
- Game.gd Level Coordinator
- GameDirector.gd
- CampaignMode.gd
- TeamManager.gd
- StatusEffectDefinition / StatusEffectInstance
- ItemDefinition
- Multiplayer.gd
- GameState
- CharacterPreset.gd
- _spawn_lobby_bots
- Resource
- InventoryDropArea.gd
- _clear_action_progress
- Lore Ideas Notes
- ShopStock.gd
- _receive_snapshot_chunk
- Open Design Decisions and Historical Conflicts
- copilot-instructions.md
- _get_category_key

## God Nodes (most connected - your core abstractions)
1. `is_empty()` - 75 edges
2. `_perform_attack()` - 24 edges
3. `_process()` - 21 edges
4. `_is_network_game()` - 19 edges
5. `Content Architecture Guide` - 19 edges
6. `_ready()` - 18 edges
7. `_network_api()` - 16 edges
8. `get_character()` - 15 edges
9. `_spawn_lobby_bots()` - 15 edges
10. `get_inventory_system()` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Dungeons Project README` --conceptually_related_to--> `Dungeons Game Icon`  [INFERRED]
  README.md → icon.svg
- `_on_save_pressed()` --calls--> `to_dictionary()`  [INFERRED]
  scripts/Character/CharacterCreation.gd → scripts/Character/CharacterData.gd
- `validate()` --calls--> `is_empty()`  [INFERRED]
  scripts/Character/CharacterPreset.gd → scripts/Systems/Items/ItemEffect.gd
- `_ready()` --calls--> `place_at_player()`  [INFERRED]
  scripts/Gameplay/Game.gd → scripts/Gameplay/Systems/GameCamera.gd
- `get_display_name()` --calls--> `is_empty()`  [INFERRED]
  scripts/Systems/Items/ItemDefinition.gd → scripts/Systems/Items/ItemEffect.gd

## Import Cycles
- None detected.

## Communities (50 total, 4 thin omitted)

### Community 0 - "Núcleo de Game.gd"
Cohesion: 0.10
Nodes (34): Game, _apply_remote_player_transform(), _broadcast_player_transform(), _change_session_scene_locally(), _check_mission_end(), _end_mission_in_defeat(), _find_enemy_by_network_id(), _follow_camera() (+26 more)

### Community 1 - "Reglas de arquitectura"
Cohesion: 0.20
Nodes (15): Data-Driven Campaign and Mission Flow, CampaignDefinition, CampaignTwistDefinition, Climax / Escape Campaign Finale Event, Crescendo / Holdout Event, Reusable Level Event Templates, Gauntlet / Infinite Horde Event, Rescate en el bosque goblin (First Campaign) (+7 more)

### Community 2 - "Salas multijugador"
Cohesion: 0.07
Nodes (57): _add_room_row(), _connect_to_room(), _on_back_pressed(), _on_connect_ip_pressed(), _on_refresh_pressed(), _process(), _ready(), _refresh_rooms() (+49 more)

### Community 3 - "Community 6"
Cohesion: 0.07
Nodes (3): ItemDefinition, get_display_name(), validate()

### Community 4 - "Audio y controles"
Cohesion: 0.06
Nodes (57): ExtrasCatalog, play_music(), _ready(), _unlock_extra_for_track(), apply_input_bindings(), _clone_binding(), _create_input_event(), get_input_binding() (+49 more)

### Community 5 - "Community 5"
Cohesion: 0.06
Nodes (58): GameVisuals, InventoryItemIcon, InventorySlotControl, ItemInstance, handle_allied_ai(), _degrade_item(), _get_mouse_world_direction(), _nearest_aimed_enemy() (+50 more)

### Community 6 - "Creación de personaje"
Cohesion: 0.09
Nodes (42): CharacterData, _appearance_name_for(), _appearance_title_for(), _apply_language_labels(), build_appearance_step(), build_archetype_step(), build_race_step(), build_talent_step() (+34 more)

### Community 7 - "Interfaz de inventario"
Cohesion: 0.09
Nodes (38): InventorySystem, _add_item_icon(), _add_section_label(), _apply_language_labels(), _mark_input_handled(), _notify_changed(), _on_back_pressed(), _on_item_activated() (+30 more)

### Community 8 - "Community 8"
Cohesion: 0.08
Nodes (32): _add_bot(), _apply_language_labels(), _archetype_translation_key(), _cleanup_room_in_solo_mode(), _format_bot_stats(), _get_available_bot_characters(), _init_slots(), _is_online_room() (+24 more)

### Community 9 - "Campaña y misiones"
Cohesion: 0.07
Nodes (35): CampaignCatalog, CampaignRouter, GameCamera, GameWallOcclusion, MissionFlow, get_campaign(), get_mission(), advance_to_next_mission() (+27 more)

### Community 10 - "Gestión de personajes"
Cohesion: 0.10
Nodes (38): _on_save_pressed(), _apply_language_labels(), build_slots(), _localized_archetype(), _localized_race(), _on_back_pressed(), _on_create_in_slot(), _on_delete_slot() (+30 more)

### Community 11 - "Interfaz de inventario"
Cohesion: 0.08
Nodes (44): RpgScreenStyle, _apply_language_labels(), _build_rpg_layout(), _localized_archetype(), _localized_tree_name(), _on_back_pressed(), _on_language_changed(), _ready() (+36 more)

### Community 12 - "HUD de juego"
Cohesion: 0.11
Nodes (34): GameplayHUD, _add_party_member_hud(), _ally_display_name(), _apply_language_labels(), clear_action_progress(), _create_action_progress(), _create_hud(), _create_party_hud() (+26 more)

### Community 13 - "Salas multijugador"
Cohesion: 0.15
Nodes (26): _apply_party_member_heal(), _apply_party_member_state(), _apply_party_state_entry(), _can_control_session_flow(), _change_session_scene(), _down_party_member(), _find_party_member_by_uid(), _handle_void_fall() (+18 more)

### Community 14 - "Núcleo de Game.gd"
Cohesion: 0.10
Nodes (15): GameHealthOrbs, MissionDefinition, _start_wave(), _simulates_enemies(), _spawn_enemy(), _spawn_health_orb(), _start_wave(), process_pickups() (+7 more)

### Community 15 - "Localización y fuentes"
Cohesion: 0.11
Nodes (16): _apply_locale(), get_language_names(), _ready(), _save_locale(), set_language_name(), set_locale(), language_changed(signal), _apply_font_to_added_node() (+8 more)

### Community 16 - "Community 9"
Cohesion: 0.20
Nodes (18): _apply_bus_volume(), _apply_language_labels(), _apply_microphone_state(), _ensure_audio_buses(), _on_back_pressed(), _on_language_changed(), _on_master_changed(), _on_microphone_changed() (+10 more)

### Community 17 - "Community 7"
Cohesion: 0.24
Nodes (11): _apply_language_labels(), _focus_selected_difficulty(), _on_back_pressed(), _on_easy_pressed(), _on_hard_pressed(), _on_language_changed(), _on_normal_pressed(), _ready() (+3 more)

### Community 18 - "Community 6"
Cohesion: 0.22
Nodes (12): GameEnemySystem, _boss_ai(), _get_enemy_avoidance_direction(), get_enemy_spawn_position(), _get_enemy_target(), handle_enemy_ai(), _set_enemy_color(), _spawn_boss_replica() (+4 more)

### Community 19 - "Menú principal"
Cohesion: 0.27
Nodes (11): _apply_language_labels(), _apply_selected_mission_style(), _mission_button_text(), _on_back_pressed(), _on_language_changed(), _on_mission_one_pressed(), _on_mission_three_pressed(), _on_mission_two_pressed() (+3 more)

### Community 20 - "Interfaz de inventario"
Cohesion: 0.32
Nodes (11): ItemCatalog, create_instance(), _ensure_loaded(), get_all_definitions(), get_definition(), has_definition(), instance_from_save_dict(), _register() (+3 more)

### Community 21 - "Ajustes gráficos"
Cohesion: 0.29
Nodes (9): _apply_language_labels(), _apply_quality(), _apply_resolution(), _apply_window_mode(), _on_apply_pressed(), _on_back_pressed(), _on_language_changed(), _ready() (+1 more)

### Community 22 - "Community 9"
Cohesion: 0.33
Nodes (7): _apply_language_labels(), _character_slot_text(), _on_back_pressed(), _on_language_changed(), _on_slot_selected(), _ready(), _unhandled_input()

### Community 25 - "_handle_bandage_input"
Cohesion: 0.12
Nodes (24): _apply_consumable_effect(), _apply_party_member_damage(), _consume_quick_item(), _cycle_consumable_slot(), _cycle_quick_inventory(), _damage_multiplier_for_direction(), _degrade_equipped_armor(), _enemy_attack() (+16 more)

### Community 27 - "_ready"
Cohesion: 0.18
Nodes (17): _apply_selected_character_loadout(), _apply_selected_character_stats(), _close_inventory_overlay(), _create_hud(), _get_active_weapon(), _get_selected_character_data(), _local_player_display_name(), _on_inventory_changed() (+9 more)

### Community 28 - "Project Guidance (AGENTS.md)"
Cohesion: 0.26
Nodes (12): Global Autoload Rule, Headless Godot Verification Workflow, Project Guidance (AGENTS.md), UI Localization and Theme Conventions, Localization via TranslationServer and CSV Catalogs, project.godot Autoload Registry, Where Code Goes Ownership Table, DungeonsTheme.tres Shared UI Theme (+4 more)

### Community 29 - "Content Architecture Guide"
Cohesion: 0.24
Nodes (12): Content Architecture Guide, Character Appearance ID Convention, Asset / Resource / Scene / Script Separation, Low-Fantasy Dark Fantasy Visual Direction, Mod Classification by Effect and Authority, Mod Installation and Management Pipeline, Stable Lowercase Content IDs, Current Game Direction (+4 more)

### Community 30 - "_sync_network_party_players"
Cohesion: 0.20
Nodes (11): _ensure_network_enemy_id(), _network_enemy_kind(), _party_state_entry(), _party_state_flags(), _prune_invalid_allies(), _send_enemy_snapshot(), _send_party_state(), _send_session_state() (+3 more)

### Community 31 - "Game.gd Level Coordinator"
Cohesion: 0.27
Nodes (10): Game.gd as Level Coordinator with Level Subclasses, Scenes Own Geometry and Spawn Markers, Demo Stabilization P0/P1 Backlog, Spanish/English Localization Base, Bastion, Gharok and Temple Prototype Test Levels, Development Roadmap, Four-Mission Goblin Vertical Slice, Game.gd Level Coordinator (+2 more)

### Community 32 - "GameDirector.gd"
Cohesion: 0.29
Nodes (10): Arena Mode (2 teams of 4), Difficulty Profiles (easy to lunatic), DirectorProfile, GameModeDefinition, Goblin / Trasgo Enemy Roster, Patrols and Stealth Encounters, Special Enemy Roles (grabber, horde-puller, tank), Versus Mode (4 players vs special team) (+2 more)

### Community 33 - "CampaignMode.gd"
Cohesion: 0.27
Nodes (5): _apply_language_labels(), _on_back_pressed(), _on_language_changed(), _ready(), _unhandled_input()

### Community 34 - "TeamManager.gd"
Cohesion: 0.27
Nodes (5): _apply_language_labels(), _on_back_pressed(), _on_language_changed(), _ready(), _unhandled_input()

### Community 35 - "StatusEffectDefinition / StatusEffectInstance"
Cohesion: 0.36
Nodes (9): AbilityDefinition, AbilityExecutor, ActorAnimationAdapter Semantic Actions, Archetype Resource and Talent Tree Lock, Shared Composable Combat State Contract, DamageContext and DamageResolver Flow, Downed / Critical / Dead and Co-op Rescue Cycle, StatusEffectDefinition / StatusEffectInstance (+1 more)

### Community 36 - "ItemDefinition"
Cohesion: 0.28
Nodes (9): Medieval Gold / Silver / Copper Economy, EffectDefinition / StatModifier, ItemDefinition, ItemInstance, Backpack and Weapon Slot Exchange Rules, CurrencySystem.gd, GameVisuals.gd, InventoryController (+1 more)

### Community 37 - "Multiplayer.gd"
Cohesion: 0.25
Nodes (4): _on_back_pressed(), _ready(), _unhandled_input(), get_connection_mode_description()

### Community 38 - "GameState"
Cohesion: 0.36
Nodes (8): Local Save File Layout, Extras catalog.json Metadata, Extras Unlockable Library, extras/ Content Folder, Extras Unlock Pipeline (catalog, GameState, AudioManager), CharacterManager, ExtrasCatalog.gd, GameState

### Community 39 - "CharacterPreset.gd"
Cohesion: 0.32
Nodes (3): CharacterPreset, to_character_dict(), validate()

### Community 40 - "_spawn_lobby_bots"
Cohesion: 0.43
Nodes (8): _create_ally_health_bar(), _create_facing_indicator(), _ensure_bot_replica(), _get_character_visual_scale(), _get_party_spawn_offset(), _party_bot_display_name(), _spawn_lobby_bots(), _spawn_remote_player()

### Community 41 - "Resource"
Cohesion: 0.29
Nodes (3): CampaignDefinition, validate(), StartingKit

### Community 42 - "InventoryDropArea.gd"
Cohesion: 0.38
Nodes (4): InventoryDropArea, _can_drop_data(), _drop_data(), item_dropped(signal)

### Community 43 - "_clear_action_progress"
Cohesion: 0.38
Nodes (7): _cancel_held_interaction(), _clear_action_progress(), _find_interaction_target(), _handle_interaction_input(), _interrupt_party_rescue(), _set_action_progress(), _try_bot_rescue_party_member()

### Community 44 - "Lore Ideas Notes"
Cohesion: 0.60
Nodes (5): The Creator and the Ages of the World, Dragons Losing Speech and Goblins Corrupting Them, Future Campaign Concepts, Lore Ideas Notes, The Vortex / El Ombligo del Mundo

### Community 45 - "ShopStock.gd"
Cohesion: 0.40
Nodes (3): is_equippable(), validate(), ShopStock

### Community 46 - "_receive_snapshot_chunk"
Cohesion: 0.40
Nodes (5): _apply_snapshot_entry(), _prune_missing_enemies(), _receive_snapshot_chunk(), _spawn_enemy_replica(), _sync_enemy_snapshot()

### Community 47 - "Open Design Decisions and Historical Conflicts"
Cohesion: 0.67
Nodes (4): Host-Authoritative ENet Multiplayer Rule, Online Direction: LAN/IP ENet then Steam P2P, Open Design Decisions and Historical Conflicts, RoomManager.gd

### Community 49 - "_get_category_key"
Cohesion: 0.67
Nodes (3): is_consumable(), is_ranged(), _get_category_key()

## Knowledge Gaps
- **34 isolated node(s):** `CampaignCatalog`, `CampaignRouter`, `CampaignDefinition`, `MissionDefinition`, `CharacterData` (+29 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 144 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `is_empty()` connect `Salas multijugador` to `Núcleo de Game.gd`, `Community 6`, `Audio y controles`, `Community 5`, `Creación de personaje`, `Interfaz de inventario`, `Community 8`, `Campaña y misiones`, `Gestión de personajes`, `Interfaz de inventario`, `HUD de juego`, `Salas multijugador`, `Núcleo de Game.gd`, `_handle_bandage_input`, `ItemEffect.gd`, `_ready`, `_sync_network_party_players`, `CharacterPreset.gd`, `_spawn_lobby_bots`, `Resource`, `ShopStock.gd`?**
  _High betweenness centrality (0.258) - this node is a cross-community bridge._
- **Are the 73 inferred relationships involving `is_empty()` (e.g. with `start_campaign()` and `_on_language_changed()`) actually correct?**
  _`is_empty()` has 73 INFERRED edges - model-reasoned connections that need verification._
- **What connects `CampaignCatalog`, `CampaignRouter`, `CampaignDefinition` to the rest of the system?**
  _34 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Núcleo de Game.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.09716599190283401 - nodes in this community are weakly interconnected._
- **Why does `activate_character()` connect `Gestión de personajes` to `Salas multijugador`, `Interfaz de inventario`?**
  _High betweenness centrality (0.022) - this node is a cross-community bridge._
- **Are the 8 inferred relationships involving `_perform_attack()` (e.g. with `get_attack_mode()` and `get_attack_range()`) actually correct?**
  _`_perform_attack()` has 8 INFERRED edges - model-reasoned connections that need verification._
- **Should `Salas multijugador` be split into smaller, more focused modules?**
  _Cohesion score 0.06573426573426573 - nodes in this community are weakly interconnected._