# Graph Report - Dungeons  (2026-10-23)

## Corpus Check
- 139 files · ~74,795 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1000 nodes · 2176 edges · 23 communities detected
- Extraction: 83% EXTRACTED · 17% INFERRED · 0% AMBIGUOUS · INFERRED: 371 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- [[_COMMUNITY_Núcleo de Game.gd|Núcleo de Game.gd]]
- [[_COMMUNITY_Reglas de arquitectura|Reglas de arquitectura]]
- [[_COMMUNITY_Salas multijugador|Salas multijugador]]
- [[_COMMUNITY_Community 6|Community 6]]
- [[_COMMUNITY_Audio y controles|Audio y controles]]
- [[_COMMUNITY_Community 5|Community 5]]
- [[_COMMUNITY_Creación de personaje|Creación de personaje]]
- [[_COMMUNITY_Interfaz de inventario|Interfaz de inventario]]
- [[_COMMUNITY_Community 8|Community 8]]
- [[_COMMUNITY_Campaña y misiones|Campaña y misiones]]
- [[_COMMUNITY_Gestión de personajes|Gestión de personajes]]
- [[_COMMUNITY_Interfaz de inventario|Interfaz de inventario]]
- [[_COMMUNITY_HUD de juego|HUD de juego]]
- [[_COMMUNITY_Salas multijugador|Salas multijugador]]
- [[_COMMUNITY_Núcleo de Game.gd|Núcleo de Game.gd]]
- [[_COMMUNITY_Localización y fuentes|Localización y fuentes]]
- [[_COMMUNITY_Community 9|Community 9]]
- [[_COMMUNITY_Community 7|Community 7]]
- [[_COMMUNITY_Community 6|Community 6]]
- [[_COMMUNITY_Menú principal|Menú principal]]
- [[_COMMUNITY_Interfaz de inventario|Interfaz de inventario]]
- [[_COMMUNITY_Ajustes gráficos|Ajustes gráficos]]
- [[_COMMUNITY_Community 9|Community 9]]

## God Nodes (most connected - your core abstractions)
1. `is_empty()` - 75 edges
2. `_perform_attack()` - 24 edges
3. `_process()` - 21 edges
4. `_ready()` - 20 edges
5. `_is_network_game()` - 19 edges
6. `Content Architecture Guide` - 19 edges
7. `_network_api()` - 16 edges
8. `get_character()` - 15 edges
9. `_spawn_lobby_bots()` - 15 edges
10. `get_inventory_system()` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Dungeons Project README` --conceptually_related_to--> `Dungeons Game Icon`  [INFERRED]
  README.md → icon.svg
- `_on_save_pressed()` --calls--> `to_dictionary()`  [INFERRED]
  scripts/Character/CharacterCreation.gd → scripts/Character/CharacterData.gd
- `_ready()` --calls--> `_ready()`  [INFERRED]
  scripts/Gameplay/BastionLevel.gd → scripts/Systems/Shop/Shop.gd
- `_ready()` --calls--> `setup_level_geometry()`  [INFERRED]
  scripts/Gameplay/Game.gd → scripts/Gameplay/Missions/MissionFlow.gd
- `_ready()` --calls--> `place_at_player()`  [INFERRED]
  scripts/Gameplay/Game.gd → scripts/Gameplay/Systems/GameCamera.gd

## Hyperedges (group relationships)
- **Campaign / Mission Data Flow** — content_architecture_campaign_definition, content_architecture_mission_definition, content_architecture_level_event_definition, project_structure_campaign_catalog, project_structure_campaign_router, project_structure_game_coordinator, project_structure_mission_flow [EXTRACTED 1.00]
- **Local Save Persistence Flow** — project_structure_game_state, project_structure_character_manager, project_structure_inventory_controller, project_structure_extras_catalog_script, content_architecture_extras_library [EXTRACTED 0.90]
- **Co-op Combat State and Rescue Flow** — content_architecture_combat_state_contract, content_architecture_down_rescue_cycle, content_architecture_damage_resolver, content_architecture_status_effect_definition, content_architecture_actor_animation_adapter, project_structure_game_coordinator, project_structure_game_enemy_system [EXTRACTED 0.90]

## Communities

### Community 0 - "Núcleo de Game.gd"
Cohesion: 0.04
Nodes (135): Game, _apply_consumable_effect(), _apply_party_member_damage(), _apply_party_member_heal(), _apply_party_member_state(), _apply_party_state_entry(), _apply_remote_player_transform(), _apply_selected_character_loadout() (+127 more)

### Community 1 - "Reglas de arquitectura"
Cohesion: 0.04
Nodes (94): Global Autoload Rule, Data-Driven Campaign and Mission Flow, Game.gd as Level Coordinator with Level Subclasses, Headless Godot Verification Workflow, Host-Authoritative ENet Multiplayer Rule, Project Guidance (AGENTS.md), Local Save File Layout, Scenes Own Geometry and Spawn Markers (+86 more)

### Community 2 - "Salas multijugador"
Cohesion: 0.06
Nodes (58): _add_room_row(), _connect_to_room(), _on_back_pressed(), _on_connect_ip_pressed(), _on_refresh_pressed(), _process(), _ready(), _refresh_rooms() (+50 more)

### Community 3 - "Community 6"
Cohesion: 0.03
Nodes (17): CampaignDefinition, CharacterPreset, to_character_dict(), validate(), ItemDefinition, get_display_name(), is_consumable(), is_equippable() (+9 more)

### Community 4 - "Audio y controles"
Cohesion: 0.06
Nodes (58): play_music(), _ready(), _unlock_extra_for_track(), AudioStreamPlayer, _apply_language_labels(), _build_controls_list(), _create_event_for_default(), _get_action_key_name() (+50 more)

### Community 5 - "Community 5"
Cohesion: 0.07
Nodes (53): _degrade_item(), _get_mouse_world_direction(), _nearest_aimed_enemy(), _nearest_enemy(), _notify_actor_resource_spent(), _perform_attack(), _set_enemy_color(), _show_ranged_projectile() (+45 more)

### Community 6 - "Creación de personaje"
Cohesion: 0.08
Nodes (50): _appearance_name_for(), _appearance_title_for(), _apply_language_labels(), build_appearance_step(), build_archetype_step(), build_race_step(), build_talent_step(), _change_appearance_value() (+42 more)

### Community 7 - "Interfaz de inventario"
Cohesion: 0.08
Nodes (44): _add_item_icon(), _add_section_label(), _apply_language_labels(), _mark_input_handled(), _notify_changed(), _on_back_pressed(), _on_item_activated(), _on_item_dropped() (+36 more)

### Community 8 - "Community 8"
Cohesion: 0.05
Nodes (27): _apply_language_labels(), _on_back_pressed(), _on_language_changed(), _ready(), _unhandled_input(), Control, InventorySlotControl, _can_drop_data() (+19 more)

### Community 9 - "Campaña y misiones"
Cohesion: 0.07
Nodes (36): CampaignCatalog, get_campaign(), get_mission(), CampaignRouter, advance_to_next_mission(), get_current_mission(), has_next_mission(), _select_mission() (+28 more)

### Community 10 - "Gestión de personajes"
Cohesion: 0.1
Nodes (38): _on_save_pressed(), add_character(), delete_character(), get_character(), get_first_empty_slot(), _load_characters(), _load_presets(), _normalize_character_data() (+30 more)

### Community 11 - "Interfaz de inventario"
Cohesion: 0.1
Nodes (38): _apply_language_labels(), _build_rpg_layout(), _localized_archetype(), _localized_tree_name(), _on_back_pressed(), _on_language_changed(), _ready(), _unhandled_input() (+30 more)

### Community 12 - "HUD de juego"
Cohesion: 0.11
Nodes (35): CanvasLayer, GameplayHUD, _add_party_member_hud(), _ally_display_name(), _apply_language_labels(), clear_action_progress(), _create_action_progress(), _create_hud() (+27 more)

### Community 13 - "Salas multijugador"
Cohesion: 0.15
Nodes (24): _add_bot(), _apply_language_labels(), _archetype_translation_key(), _cleanup_room_in_solo_mode(), _format_bot_stats(), _get_available_bot_characters(), _init_slots(), _is_online_room() (+16 more)

### Community 14 - "Núcleo de Game.gd"
Cohesion: 0.11
Nodes (16): _ready(), _start_wave(), _simulates_enemies(), _spawn_enemy(), _spawn_health_orb(), GameHealthOrbs, spawn(), _ready() (+8 more)

### Community 15 - "Localización y fuentes"
Cohesion: 0.11
Nodes (17): _apply_locale(), get_language_names(), _ready(), _save_locale(), set_language_name(), set_locale(), language_changed(signal), _apply_font_to_added_node() (+9 more)

### Community 16 - "Community 9"
Cohesion: 0.2
Nodes (18): _apply_bus_volume(), _apply_language_labels(), _apply_microphone_state(), _ensure_audio_buses(), _on_back_pressed(), _on_language_changed(), _on_master_changed(), _on_microphone_changed() (+10 more)

### Community 17 - "Community 7"
Cohesion: 0.24
Nodes (11): _apply_language_labels(), _focus_selected_difficulty(), _on_back_pressed(), _on_easy_pressed(), _on_hard_pressed(), _on_language_changed(), _on_normal_pressed(), _ready() (+3 more)

### Community 18 - "Community 6"
Cohesion: 0.22
Nodes (12): _get_enemy_spawn_position(), GameEnemySystem, _boss_ai(), _get_enemy_avoidance_direction(), get_enemy_spawn_position(), _get_enemy_target(), handle_enemy_ai(), _set_enemy_color() (+4 more)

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

## Knowledge Gaps
- **34 isolated node(s):** `CampaignCatalog`, `CampaignRouter`, `CampaignDefinition`, `MissionDefinition`, `CharacterData` (+29 more)
  These have ≤1 connection - possible missing edges or undocumented components.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `is_empty()` connect `Núcleo de Game.gd` to `Salas multijugador`, `Community 6`, `Audio y controles`, `Community 5`, `Creación de personaje`, `Interfaz de inventario`, `Community 8`, `Campaña y misiones`, `Gestión de personajes`, `Interfaz de inventario`, `HUD de juego`, `Salas multijugador`?**
  _High betweenness centrality (0.261) - this node is a cross-community bridge._
- **Why does `get_character()` connect `Gestión de personajes` to `Núcleo de Game.gd`, `Salas multijugador`, `Interfaz de inventario`, `Salas multijugador`?**
  _High betweenness centrality (0.021) - this node is a cross-community bridge._
- **Why does `_spawn_lobby_bots()` connect `Núcleo de Game.gd` to `Gestión de personajes`, `Interfaz de inventario`, `Community 5`?**
  _High betweenness centrality (0.021) - this node is a cross-community bridge._
- **Are the 73 inferred relationships involving `is_empty()` (e.g. with `start_campaign()` and `_on_language_changed()`) actually correct?**
  _`is_empty()` has 73 INFERRED edges - model-reasoned connections that need verification._
- **Are the 8 inferred relationships involving `_perform_attack()` (e.g. with `get_attack_mode()` and `get_attack_range()`) actually correct?**
  _`_perform_attack()` has 8 INFERRED edges - model-reasoned connections that need verification._
- **Are the 5 inferred relationships involving `_ready()` (e.g. with `setup()` and `setup_level_geometry()`) actually correct?**
  _`_ready()` has 5 INFERRED edges - model-reasoned connections that need verification._
- **What connects `CampaignCatalog`, `CampaignRouter`, `CampaignDefinition` to the rest of the system?**
  _34 weakly-connected nodes found - possible documentation gaps or missing edges._