# Graph Report - Dungeons  (2026-10-21)

## Corpus Check
- 92 files · ~64,318 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 884 nodes · 1862 edges · 22 communities detected
- Extraction: 88% EXTRACTED · 12% INFERRED · 0% AMBIGUOUS · INFERRED: 220 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- [[_COMMUNITY_Núcleo de Game.gd|Núcleo de Game.gd]]
- [[_COMMUNITY_Reglas de arquitectura|Reglas de arquitectura]]
- [[_COMMUNITY_Audio y controles|Audio y controles]]
- [[_COMMUNITY_Salas multijugador|Salas multijugador]]
- [[_COMMUNITY_Creación de personaje|Creación de personaje]]
- [[_COMMUNITY_Menú principal|Menú principal]]
- [[_COMMUNITY_Community 6|Community 6]]
- [[_COMMUNITY_Campaña y misiones|Campaña y misiones]]
- [[_COMMUNITY_Gestión de personajes|Gestión de personajes]]
- [[_COMMUNITY_Interfaz de inventario|Interfaz de inventario]]
- [[_COMMUNITY_HUD de juego|HUD de juego]]
- [[_COMMUNITY_Pantallas RPG y monedas|Pantallas RPG y monedas]]
- [[_COMMUNITY_Equipo y bots|Equipo y bots]]
- [[_COMMUNITY_Localización y fuentes|Localización y fuentes]]
- [[_COMMUNITY_Visuales de juego|Visuales de juego]]
- [[_COMMUNITY_Ajustes de audio|Ajustes de audio]]
- [[_COMMUNITY_Selección de dificultad|Selección de dificultad]]
- [[_COMMUNITY_Menú principal|Menú principal]]
- [[_COMMUNITY_Ajustes gráficos|Ajustes gráficos]]
- [[_COMMUNITY_Menú principal|Menú principal]]
- [[_COMMUNITY_Campaña y misiones|Campaña y misiones]]
- [[_COMMUNITY_Zona de arrastre|Zona de arrastre]]

## God Nodes (most connected - your core abstractions)
1. `_ready()` - 19 edges
2. `_is_network_game()` - 19 edges
3. `_process()` - 19 edges
4. `Content Architecture Guide` - 19 edges
5. `_network_api()` - 16 edges
6. `get_character()` - 15 edges
7. `_perform_attack()` - 15 edges
8. `_simulates_enemies()` - 13 edges
9. `_spawn_lobby_bots()` - 13 edges
10. `get_inventory_system()` - 13 edges

## Surprising Connections (you probably didn't know these)
- `Dungeons Project README` --conceptually_related_to--> `Dungeons Game Icon`  [INFERRED]
  README.md → icon.svg
- `_on_save_pressed()` --calls--> `to_dictionary()`  [INFERRED]
  scripts/Character/CharacterCreation.gd → scripts/Character/CharacterData.gd
- `_ready()` --calls--> `_ready()`  [INFERRED]
  scripts/Gameplay/BastionLevel.gd → scripts/Systems/Shop.gd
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
Nodes (134): Game, _apply_party_member_damage(), _apply_party_member_heal(), _apply_party_member_state(), _apply_party_state_entry(), _apply_remote_player_transform(), _apply_selected_character_loadout(), _apply_selected_character_stats() (+126 more)

### Community 1 - "Reglas de arquitectura"
Cohesion: 0.04
Nodes (94): Global Autoload Rule, Data-Driven Campaign and Mission Flow, Game.gd as Level Coordinator with Level Subclasses, Headless Godot Verification Workflow, Host-Authoritative ENet Multiplayer Rule, Project Guidance (AGENTS.md), Local Save File Layout, Scenes Own Geometry and Spawn Markers (+86 more)

### Community 2 - "Audio y controles"
Cohesion: 0.06
Nodes (58): play_music(), _ready(), _unlock_extra_for_track(), AudioStreamPlayer, _apply_language_labels(), _build_controls_list(), _create_event_for_default(), _get_action_key_name() (+50 more)

### Community 3 - "Salas multijugador"
Cohesion: 0.06
Nodes (58): _on_ready_pressed(), _start_selected_mission(), _add_room_row(), _connect_to_room(), _on_back_pressed(), _on_connect_ip_pressed(), _on_refresh_pressed(), _process() (+50 more)

### Community 4 - "Creación de personaje"
Cohesion: 0.08
Nodes (50): _appearance_name_for(), _appearance_title_for(), _apply_language_labels(), build_appearance_step(), build_archetype_step(), build_race_step(), build_talent_step(), _change_appearance_value() (+42 more)

### Community 5 - "Menú principal"
Cohesion: 0.05
Nodes (26): _apply_language_labels(), _on_back_pressed(), _on_language_changed(), _ready(), _unhandled_input(), Control, InventoryItemIcon, _draw() (+18 more)

### Community 6 - "Community 6"
Cohesion: 0.06
Nodes (32): _ready(), _start_wave(), CampaignDefinition, _get_enemy_spawn_position(), _get_total_waves_for_mission(), _spawn_enemy(), _spawn_health_orb(), GameEnemySystem (+24 more)

### Community 7 - "Campaña y misiones"
Cohesion: 0.08
Nodes (35): CampaignCatalog, get_campaign(), get_mission(), CampaignRouter, advance_to_next_mission(), get_current_mission(), has_next_mission(), _select_mission() (+27 more)

### Community 8 - "Gestión de personajes"
Cohesion: 0.1
Nodes (37): _on_save_pressed(), add_character(), delete_character(), get_character(), get_first_empty_slot(), _load_characters(), _notification(), _process() (+29 more)

### Community 9 - "Interfaz de inventario"
Cohesion: 0.09
Nodes (38): _add_item_icon(), _add_section_label(), _apply_language_labels(), _build_rpg_layout(), _notify_changed(), _on_back_pressed(), _on_item_dropped(), _on_language_changed() (+30 more)

### Community 10 - "HUD de juego"
Cohesion: 0.11
Nodes (36): CanvasLayer, GameplayHUD, _add_party_member_hud(), _ally_display_name(), _apply_language_labels(), clear_action_progress(), _create_action_progress(), _create_hud() (+28 more)

### Community 11 - "Pantallas RPG y monedas"
Cohesion: 0.12
Nodes (30): _apply_language_labels(), _build_rpg_layout(), _localized_archetype(), _localized_tree_name(), _on_back_pressed(), _on_language_changed(), _ready(), _unhandled_input() (+22 more)

### Community 12 - "Equipo y bots"
Cohesion: 0.15
Nodes (24): _add_bot(), _apply_language_labels(), _archetype_translation_key(), _cleanup_room_in_solo_mode(), _format_bot_stats(), _get_available_bot_characters(), _init_slots(), _is_online_room() (+16 more)

### Community 13 - "Localización y fuentes"
Cohesion: 0.11
Nodes (17): _apply_locale(), get_language_names(), _ready(), _save_locale(), set_language_name(), set_locale(), language_changed(signal), _apply_font_to_added_node() (+9 more)

### Community 14 - "Visuales de juego"
Cohesion: 0.2
Nodes (20): _set_enemy_color(), GameVisuals, add_ally_health_bar(), add_ally_visuals(), add_boss_model(), _add_capsule_collider(), _add_consumable_visual(), add_enemy_visuals() (+12 more)

### Community 15 - "Ajustes de audio"
Cohesion: 0.2
Nodes (18): _apply_bus_volume(), _apply_language_labels(), _apply_microphone_state(), _ensure_audio_buses(), _on_back_pressed(), _on_language_changed(), _on_master_changed(), _on_microphone_changed() (+10 more)

### Community 16 - "Selección de dificultad"
Cohesion: 0.24
Nodes (11): _apply_language_labels(), _focus_selected_difficulty(), _on_back_pressed(), _on_easy_pressed(), _on_hard_pressed(), _on_language_changed(), _on_normal_pressed(), _ready() (+3 more)

### Community 17 - "Menú principal"
Cohesion: 0.27
Nodes (11): _apply_language_labels(), _apply_selected_mission_style(), _mission_button_text(), _on_back_pressed(), _on_language_changed(), _on_mission_one_pressed(), _on_mission_three_pressed(), _on_mission_two_pressed() (+3 more)

### Community 18 - "Ajustes gráficos"
Cohesion: 0.29
Nodes (9): _apply_language_labels(), _apply_quality(), _apply_resolution(), _apply_window_mode(), _on_apply_pressed(), _on_back_pressed(), _on_language_changed(), _ready() (+1 more)

### Community 19 - "Menú principal"
Cohesion: 0.33
Nodes (7): _apply_language_labels(), _character_slot_text(), _on_back_pressed(), _on_language_changed(), _on_slot_selected(), _ready(), _unhandled_input()

### Community 20 - "Campaña y misiones"
Cohesion: 0.32
Nodes (5): MissionFlow, setup_level_geometry(), _update_gharok_objective(), update_objective(), _update_temple_objective()

### Community 21 - "Zona de arrastre"
Cohesion: 0.47
Nodes (5): InventoryDropArea, _can_drop_data(), _drop_data(), item_dropped(signal), PanelContainer

## Knowledge Gaps
- **29 isolated node(s):** `CampaignCatalog`, `CampaignRouter`, `CampaignDefinition`, `MissionDefinition`, `CharacterData` (+24 more)
  These have ≤1 connection - possible missing edges or undocumented components.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `get_character()` connect `Gestión de personajes` to `Núcleo de Game.gd`, `Pantallas RPG y monedas`, `Salas multijugador`, `Equipo y bots`?**
  _High betweenness centrality (0.037) - this node is a cross-community bridge._
- **Why does `leave_room()` connect `Equipo y bots` to `Gestión de personajes`, `Núcleo de Game.gd`, `Salas multijugador`, `Menú principal`?**
  _High betweenness centrality (0.025) - this node is a cross-community bridge._
- **Why does `_spawn_lobby_bots()` connect `Núcleo de Game.gd` to `Gestión de personajes`, `Salas multijugador`, `Visuales de juego`, `Campaña y misiones`?**
  _High betweenness centrality (0.023) - this node is a cross-community bridge._
- **Are the 4 inferred relationships involving `_ready()` (e.g. with `setup()` and `setup_level_geometry()`) actually correct?**
  _`_ready()` has 4 INFERRED edges - model-reasoned connections that need verification._
- **What connects `CampaignCatalog`, `CampaignRouter`, `CampaignDefinition` to the rest of the system?**
  _29 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Núcleo de Game.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.04 - nodes in this community are weakly interconnected._
- **Should `Reglas de arquitectura` be split into smaller, more focused modules?**
  _Cohesion score 0.04 - nodes in this community are weakly interconnected._