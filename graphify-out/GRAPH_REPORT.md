# Graph Report - Dungeons  (2026-10-03)

## Corpus Check
- 80 files · ~65,519 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 568 nodes · 993 edges · 28 communities detected
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 114 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- [[_COMMUNITY_Community 0|Community 0]]
- [[_COMMUNITY_Community 1|Community 1]]
- [[_COMMUNITY_Community 2|Community 2]]
- [[_COMMUNITY_Community 3|Community 3]]
- [[_COMMUNITY_Community 4|Community 4]]
- [[_COMMUNITY_Community 5|Community 5]]
- [[_COMMUNITY_Community 6|Community 6]]
- [[_COMMUNITY_Community 7|Community 7]]
- [[_COMMUNITY_Community 8|Community 8]]
- [[_COMMUNITY_Community 9|Community 9]]
- [[_COMMUNITY_Community 10|Community 10]]
- [[_COMMUNITY_Community 11|Community 11]]
- [[_COMMUNITY_Community 12|Community 12]]
- [[_COMMUNITY_Community 13|Community 13]]
- [[_COMMUNITY_Community 14|Community 14]]
- [[_COMMUNITY_Community 15|Community 15]]
- [[_COMMUNITY_Community 16|Community 16]]
- [[_COMMUNITY_Community 17|Community 17]]
- [[_COMMUNITY_Community 18|Community 18]]
- [[_COMMUNITY_Community 19|Community 19]]
- [[_COMMUNITY_Community 20|Community 20]]
- [[_COMMUNITY_Community 21|Community 21]]
- [[_COMMUNITY_Community 22|Community 22]]
- [[_COMMUNITY_Community 23|Community 23]]
- [[_COMMUNITY_Community 24|Community 24]]
- [[_COMMUNITY_Community 25|Community 25]]
- [[_COMMUNITY_Community 26|Community 26]]
- [[_COMMUNITY_Community 27|Community 27]]

## God Nodes (most connected - your core abstractions)
1. `_process()` - 16 edges
2. `_ready()` - 13 edges
3. `get_character()` - 10 edges
4. `get_inventory_system()` - 10 edges
5. `_perform_attack()` - 9 edges
6. `update_step()` - 8 edges
7. `build_talent_step()` - 8 edges
8. `build_appearance_step()` - 8 edges
9. `_select_category()` - 8 edges
10. `_ready()` - 8 edges

## Surprising Connections (you probably didn't know these)
- `_on_save_pressed()` --calls--> `to_dictionary()`  [INFERRED]
  scripts/Character/CharacterCreation.gd → scripts/Character/CharacterData.gd
- `_ready()` --calls--> `_ready()`  [INFERRED]
  scripts/Gameplay/BastionLevel.gd → scripts/Systems/Shop.gd
- `_ready()` --calls--> `setup_level_geometry()`  [INFERRED]
  scripts/Gameplay/Game.gd → scripts/Gameplay/Missions/MissionFlow.gd
- `_ready()` --calls--> `_ready()`  [INFERRED]
  scripts/Gameplay/GharokLevel.gd → scripts/Systems/Shop.gd
- `_start_selected_mission()` --calls--> `start_campaign()`  [INFERRED]
  scripts/Campaign/Lobby.gd → scripts/Campaign/CampaignRouter.gd

## Communities

### Community 0 - "Community 0"
Cohesion: 0.06
Nodes (63): _apply_selected_character_stats(), _apply_temporary_item(), _check_mission_end(), _consume_quick_item(), _create_ally_health_bar(), _create_facing_indicator(), _create_hud(), _cycle_consumable_slot() (+55 more)

### Community 1 - "Community 1"
Cohesion: 0.08
Nodes (28): _build_rpg_layout(), _ready(), Control, _on_back_pressed(), _unhandled_input(), get_inventory_system(), InventorySlotControl, _can_drop_data() (+20 more)

### Community 2 - "Community 2"
Cohesion: 0.11
Nodes (31): _appearance_name_for(), _appearance_title_for(), build_appearance_step(), build_archetype_step(), build_race_step(), build_talent_step(), _change_appearance_value(), clear_options() (+23 more)

### Community 3 - "Community 3"
Cohesion: 0.09
Nodes (23): CampaignCatalog, get_campaign(), get_mission(), CampaignRouter, advance_to_next_mission(), get_current_mission(), has_next_mission(), _select_mission() (+15 more)

### Community 4 - "Community 4"
Cohesion: 0.1
Nodes (31): _add_item_icon(), _add_section_label(), _build_rpg_layout(), _notify_changed(), _on_back_pressed(), _on_item_dropped(), _on_unequip_drop(), _ready() (+23 more)

### Community 5 - "Community 5"
Cohesion: 0.08
Nodes (18): _ready(), _start_wave(), CampaignDefinition, Game, _spawn_enemy(), _spawn_health_orb(), GameHealthOrbs, spawn() (+10 more)

### Community 6 - "Community 6"
Cohesion: 0.09
Nodes (20): notify_inventory_changed(), inventory_changed(signal), _apply_font_to_tree(), _load_font(), _ready(), Node, _add_room_row(), _on_back_pressed() (+12 more)

### Community 7 - "Community 7"
Cohesion: 0.07
Nodes (26): Project Guidance, Base funcional, Cómo leerla, Decisiones abiertas y conflictos del archivo histórico, Dirección vigente, En curso o por verificar, Estado actual comprobado, Fase 0: fijar el diseño y estabilizar el prototipo (+18 more)

### Community 8 - "Community 8"
Cohesion: 0.16
Nodes (22): _build_controls_list(), _create_event_for_default(), _get_action_key_name(), _on_back_pressed(), _on_key_button_pressed(), _on_reset_pressed(), _ready(), _setup_default_actions() (+14 more)

### Community 9 - "Community 9"
Cohesion: 0.16
Nodes (14): _add_bot(), _get_available_bot_characters(), _init_slots(), _on_back_pressed(), _on_manage_bot(), _on_ready_pressed(), _on_remove_bot(), _on_slot_option_selected() (+6 more)

### Community 10 - "Community 10"
Cohesion: 0.2
Nodes (18): CanvasLayer, _update_hud(), GameplayHUD, _add_party_member_hud(), _create_hud(), _create_party_hud(), _create_quick_inventory_hud(), _get_party_item_summary() (+10 more)

### Community 11 - "Community 11"
Cohesion: 0.2
Nodes (15): _on_save_pressed(), add_character(), delete_character(), get_character(), get_first_empty_slot(), _ready(), _seed_default_characters(), build_slots() (+7 more)

### Community 12 - "Community 12"
Cohesion: 0.24
Nodes (16): _set_enemy_color(), GameVisuals, add_ally_health_bar(), add_ally_visuals(), add_boss_model(), _add_capsule_collider(), add_enemy_visuals(), _add_facing_indicator() (+8 more)

### Community 13 - "Community 13"
Cohesion: 0.2
Nodes (12): _apply_bus_volume(), _apply_microphone_state(), _ensure_audio_buses(), _on_back_pressed(), _on_master_changed(), _on_microphone_changed(), _on_microphone_enabled_toggled(), _on_music_changed() (+4 more)

### Community 14 - "Community 14"
Cohesion: 0.12
Nodes (17): Arquitectura de contenido, Buffs y debuffs, Catálogo de objetos, Combinatoria teórica, Convención de IDs de apariencia, Definición, Ensamblado, Escenas y modelos (+9 more)

### Community 15 - "Community 15"
Cohesion: 0.18
Nodes (12): _get_enemy_spawn_position(), _handle_enemy_ai(), GameEnemySystem, _boss_ai(), _get_enemy_avoidance_direction(), get_enemy_spawn_position(), _get_enemy_target(), handle_enemy_ai() (+4 more)

### Community 16 - "Community 16"
Cohesion: 0.24
Nodes (12): _get_entry_by_id(), _language(), _on_back_pressed(), _on_gallery_pressed(), _on_item_selected(), _on_lore_pressed(), _on_music_pressed(), _ready() (+4 more)

### Community 17 - "Community 17"
Cohesion: 0.16
Nodes (8): play_music(), _ready(), AudioStreamPlayer, _play_level_music(), _apply_language_labels(), _on_quit_pressed(), _ready(), _unhandled_input()

### Community 18 - "Community 18"
Cohesion: 0.27
Nodes (5): _apply_language_labels(), _on_back_pressed(), _on_language_selected(), _ready(), _unhandled_input()

### Community 19 - "Community 19"
Cohesion: 0.33
Nodes (6): _apply_quality(), _apply_resolution(), _apply_window_mode(), _on_apply_pressed(), _on_back_pressed(), _unhandled_input()

### Community 20 - "Community 20"
Cohesion: 0.29
Nodes (2): _on_back_pressed(), _unhandled_input()

### Community 21 - "Community 21"
Cohesion: 0.29
Nodes (2): _on_back_pressed(), _unhandled_input()

### Community 22 - "Community 22"
Cohesion: 0.32
Nodes (5): MissionFlow, setup_level_geometry(), _update_gharok_objective(), update_objective(), _update_temple_objective()

### Community 23 - "Community 23"
Cohesion: 0.29
Nodes (2): _on_back_pressed(), _unhandled_input()

### Community 24 - "Community 24"
Cohesion: 0.38
Nodes (4): _on_back_pressed(), _on_slot_selected(), _ready(), _unhandled_input()

### Community 25 - "Community 25"
Cohesion: 0.47
Nodes (5): InventoryItemIcon, _draw(), _get_drag_data(), _make_box(), setup()

### Community 26 - "Community 26"
Cohesion: 0.47
Nodes (5): InventoryDropArea, _can_drop_data(), _drop_data(), item_dropped(signal), PanelContainer

### Community 27 - "Community 27"
Cohesion: 1.0
Nodes (2): extras/README.md, Extras del juego

## Knowledge Gaps
- **56 isolated node(s):** `CampaignCatalog`, `CampaignRouter`, `CampaignDefinition`, `MissionDefinition`, `CharacterData` (+51 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **Thin community `Community 20`** (8 nodes): `_on_back_pressed()`, `_on_campaign_pressed()`, `_on_continue_pressed()`, `_on_survival_pressed()`, `_ready()`, `_unhandled_input()`, `CampaignMode.tscn`, `CampaignMode.gd`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 21`** (8 nodes): `TeamManager.tscn`, `TeamManager.gd`, `_on_add_member_pressed()`, `_on_back_pressed()`, `_on_continue_pressed()`, `_on_remove_member_pressed()`, `_ready()`, `_unhandled_input()`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 23`** (8 nodes): `_on_back_pressed()`, `_on_create_pressed()`, `_on_friends_pressed()`, `_on_join_pressed()`, `_ready()`, `_unhandled_input()`, `Multiplayer.tscn`, `Multiplayer.gd`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Community 27`** (2 nodes): `extras/README.md`, `Extras del juego`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `get_inventory_system()` connect `Community 1` to `Community 0`, `Community 10`, `Community 4`, `Community 6`?**
  _High betweenness centrality (0.038) - this node is a cross-community bridge._
- **Why does `get_character()` connect `Community 11` to `Community 0`, `Community 9`, `Community 1`?**
  _High betweenness centrality (0.037) - this node is a cross-community bridge._
- **Why does `setup()` connect `Community 0` to `Community 1`, `Community 4`?**
  _High betweenness centrality (0.021) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `_ready()` (e.g. with `setup()` and `setup_level_geometry()`) actually correct?**
  _`_ready()` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Are the 7 inferred relationships involving `get_character()` (e.g. with `_get_available_bot_characters()` and `_add_bot()`) actually correct?**
  _`get_character()` has 7 INFERRED edges - model-reasoned connections that need verification._
- **What connects `CampaignCatalog`, `CampaignRouter`, `CampaignDefinition` to the rest of the system?**
  _56 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Community 0` be split into smaller, more focused modules?**
  _Cohesion score 0.06 - nodes in this community are weakly interconnected._