extends Control

const CampaignRouterSystem = preload("res://scripts/Campaign/CampaignRouter.gd")
const CampaignCatalogSystem = preload("res://scripts/Campaign/CampaignCatalog.gd")
const DifficultyCatalogSystem = preload("res://scripts/Campaign/DifficultyCatalog.gd")

@onready var title_label: Label = $Margin/VBox/Title
@onready var character_button: Button = %CharacterButton
@onready var inventory_button: Button = %InventoryButton
@onready var shop_button: Button = %ShopButton
@onready var ready_button: Button = %ReadyButton
@onready var campaign_button: Button = %CampaignButton
@onready var back_button: Button = %BackButton
@onready var slot_container: HBoxContainer = %SlotContainer
@onready var mission_text: Label = $Margin/VBox/MissionInfo/MissionText

var slot_data: Array = []
var preset_bots: Array = [
	{"name_key": "UI_PRESET_GUARDIAN", "role_key": "UI_ROLE_TANK", "stats": {"health": 110, "shield": 75, "resistance": 12}},
	{"name_key": "UI_PRESET_MAGE", "role_key": "UI_ROLE_ARCANE", "stats": {"mana": 120, "power": 14, "energy": 90}},
	{"name_key": "UI_PRESET_RANGER", "role_key": "UI_ROLE_STEALTH", "stats": {"agility": 14, "power": 12, "energy": 100}},
	{"name_key": "UI_PRESET_PALADIN", "role_key": "UI_ROLE_DEFENSE", "stats": {"health": 100, "resistance": 15, "power": 10}},
]

func _ready() -> void:
	_cleanup_room_in_solo_mode()
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		# Entrar al lobby siempre devuelve las pantallas al personaje jugable.
		game_state.managed_character_slot = -1
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_music"):
		audio_manager.play_music("res://extras/music/th06_01.wav")
		
	_init_slots()
	title_label.custom_minimum_size = Vector2(0, 30)
	title_label.add_theme_font_size_override("font_size", 28)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_setup_action_buttons()
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	character_button.pressed.connect(_on_character_pressed)
	inventory_button.pressed.connect(_on_inventory_pressed)
	shop_button.pressed.connect(_on_shop_pressed)
	ready_button.pressed.connect(_on_ready_pressed)
	campaign_button.pressed.connect(_on_campaign_pressed)
	back_button.pressed.connect(_on_back_pressed)
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_online_room():
		if not room_manager.room_players_changed.is_connected(_on_room_players_changed):
			room_manager.room_players_changed.connect(_on_room_players_changed)
		_on_room_players_changed()
	_refresh_slots()
	character_button.grab_focus()

func _cleanup_room_in_solo_mode() -> void:
	var game_state = get_node_or_null("/root/GameState")
	var room_manager = get_node_or_null("/root/RoomManager")
	if (
		game_state != null
		and game_state.current_mode != "multiplayer"
		and room_manager != null
		and not str(room_manager.active_room_id).is_empty()
	):
		room_manager.leave_room()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	_refresh_slots()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_TEAM_LOBBY")
	character_button.text = tr("UI_MY_CHARACTER")
	inventory_button.text = tr("UI_INVENTORY")
	shop_button.text = tr("UI_SHOP")
	campaign_button.text = tr("UI_CAMPAIGN")
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_online_room():
		ready_button.text = tr("UI_START_MISSION") if room_manager.is_host else tr("UI_MARK_READY")
	else:
		ready_button.text = tr("UI_READY")
	back_button.text = tr("UI_BACK")
	_update_mission_text()

func _setup_action_buttons() -> void:
	var actions: Array[Button] = [character_button, inventory_button, shop_button, campaign_button, ready_button, back_button]
	for button in actions:
		button.custom_minimum_size = Vector2(120, 54)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = false
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _init_slots() -> void:
	slot_data.clear()
	var game_state = get_node_or_null("/root/GameState")
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_online_room():
		for party_slot_index in range(4):
			var party_slot: Dictionary = room_manager.party_slots[party_slot_index] if party_slot_index < room_manager.party_slots.size() else {"state": "closed"}
			var state := str(party_slot.get("state", "closed"))
			if state == "player":
				var peer_id := int(party_slot.get("peer_id", -1))
				slot_data.append({
					"state": "player",
					"slot_status": "player",
					"bot_name": str(party_slot.get("name", tr("UI_PLAYER"))),
					"bot_name_key": "",
					"bot_role_key": "UI_ROOM_CREATOR" if peer_id == 1 else "UI_PLAYER",
					"bot_stats": {},
					"bot_custom": false,
					"is_room_creator": peer_id == 1,
					"ready": bool(party_slot.get("ready", false)),
				})
			elif state == "bot":
				var bot_data: Dictionary = party_slot.get("character_data", {})
				var archetype := str(bot_data.get("archetype", ""))
				var source_slot := int(party_slot.get("source_slot", -1))
				slot_data.append({
					"state": "bot",
					"slot_status": "bot",
					"bot_name": str(bot_data.get("name", tr("UI_CHARACTER"))),
					"bot_name_key": "",
					"bot_role_key": _archetype_translation_key(archetype),
					"bot_stats": {
						"health": bot_data.get("max_health", 100),
						"resistance": bot_data.get("resistance", 10),
						"power": bot_data.get("power", 10),
					},
					"bot_custom": true,
					"bot_source_slot": source_slot,
					"is_room_creator": false,
				})
			else:
				slot_data.append({
					"state": "empty",
					"slot_status": "open" if state == "open" else "closed",
					"bot_name": "",
					"bot_role_key": "",
					"bot_stats": {},
					"bot_custom": false,
					"is_room_creator": false,
				})
		return

	var host_name = ""
	var manager = get_node_or_null("/root/CharacterManager")
	if game_state != null and game_state.selected_character_slot >= 0:
		host_name = game_state.selected_character_name

	for index in range(4):
		if index == 0:
			slot_data.append({
				"state": "player",
				"slot_status": "player",
				"bot_name": host_name,
				"bot_name_key": "UI_YOUR_CHARACTER" if host_name.is_empty() else "",
				"bot_role_key": "UI_ROLE_PARTY_LEADER",
				"bot_stats": {"health": 100, "mana": 80, "power": 10},
				"bot_custom": true,
				"is_room_creator": true,
			})
			continue
		var source_slot := -1
		var closed := false
		if game_state != null:
			source_slot = game_state.get_lobby_bot_source(index)
			closed = game_state.is_lobby_slot_closed(index)
			if source_slot == game_state.selected_character_slot:
				source_slot = -1
		var bot_data = manager.get_character(source_slot) if manager != null else null
		if source_slot >= 0 and bot_data != null:
			slot_data.append(_make_bot_slot_data(source_slot, bot_data))
			continue
		if game_state != null and source_slot >= 0:
			# El perfil guardado ya no existe: liberar la ranura en vez de
			# dejar un bot fantasma que no se puede administrar.
			game_state.set_lobby_bot_source(index, -1)
			_save_lobby_state()
		slot_data.append({
			"state": "empty",
			"slot_status": "closed" if closed else "open",
			"bot_name": "",
			"bot_role_key": "",
			"bot_stats": {},
			"bot_custom": false,
			"is_room_creator": false,
		})

func _make_bot_slot_data(source_slot: int, data: Dictionary) -> Dictionary:
	var effective := TalentCatalog.effective_stats(data)
	return {
		"state": "bot",
		"slot_status": "bot",
		"bot_name": str(data.get("name", tr("UI_CHARACTER"))),
		"bot_role_key": _archetype_translation_key(str(data.get("archetype", ""))),
		"bot_stats": {
			"health": effective.get("max_health", 100),
			"resistance": effective.get("resistance", 10),
			"power": effective.get("power", 10),
		},
		"bot_custom": true,
		"bot_source_slot": source_slot,
		"is_room_creator": false,
	}

func _save_lobby_state() -> void:
	if _is_online_room():
		return
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.save_game_progress()

func _refresh_slots() -> void:
	for child in slot_container.get_children():
		child.queue_free()

	for slot_index in range(slot_data.size()):
		var slot = slot_data[slot_index]
		var panel = PanelContainer.new()
		panel.custom_minimum_size = Vector2(190, 330)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var vbox = VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_theme_constant_override("separation", 8)

		var title = Label.new()
		title.text = tr("UI_ROOM_CREATOR") if slot["is_room_creator"] else tr("UI_SLOT_NUMBER") % (slot_index + 1)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 22)
		vbox.add_child(title)

		var status_label = Label.new()
		if slot["state"] == "player":
			status_label.text = tr("UI_PLAYER")
		elif slot["state"] == "empty":
			status_label.text = tr("UI_SLOT_OPEN") if slot["slot_status"] == "open" else tr("UI_SLOT_CLOSED")
		else:
			status_label.text = tr("UI_CUSTOM_BOT") if slot["bot_custom"] else tr("UI_PRESET_BOT")
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_label.modulate = Color(0.8, 0.8, 1.0, 1.0)
		vbox.add_child(status_label)

		var portrait = Panel.new()
		portrait.custom_minimum_size = Vector2(0, 120)
		portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_child(portrait)

		if slot["state"] == "empty":
			var room_manager = get_node_or_null("/root/RoomManager")
			var can_manage_bots: bool = not _is_online_room() or room_manager.is_host
			if can_manage_bots:
				var option_button = OptionButton.new()
				option_button.add_item(tr("UI_SLOT_OPEN"))
				option_button.add_item(tr("UI_SLOT_CLOSED"))
				var available = _get_available_bot_characters()
				for bot in available:
					var data = bot["data"]
					option_button.add_item(tr("UI_BOT_OPTION") % data.get("name", tr("UI_CHARACTER")))
					option_button.set_item_metadata(option_button.item_count - 1, bot["slot"])
					option_button.set_item_tooltip(option_button.item_count - 1, "%s - %s" % [
						data.get("name", tr("UI_CHARACTER")),
						_localized_archetype(str(data.get("archetype", "físico"))),
					])
				option_button.selected = 0 if slot["slot_status"] == "open" else 1
				option_button.item_selected.connect(func(index: int): _on_slot_option_selected(slot_index, index, option_button))
				vbox.add_child(option_button)

			var info_label = Label.new()
			info_label.text = tr("UI_SLOT_OPEN") if slot["slot_status"] == "open" else tr("UI_SLOT_CLOSED")
			info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(info_label)
		else:
			var bot_name = Label.new()
			bot_name.text = tr(slot["bot_name_key"]) if slot.get("bot_name_key", "") != "" else slot["bot_name"]
			bot_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(bot_name)

			var bot_role = Label.new()
			bot_role.text = tr(slot["bot_role_key"]) if slot["bot_role_key"] != "" else ""
			if slot["state"] == "player" and slot.has("ready"):
				bot_role.text = "%s • %s" % [
					bot_role.text,
					tr("UI_PLAYER_READY") if slot["ready"] else tr("UI_PLAYER_NOT_READY"),
				]
			bot_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(bot_role)

			if slot["state"] == "bot":
				var stats_label = Label.new()
				stats_label.text = _format_bot_stats(slot["bot_stats"])
				stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				vbox.add_child(stats_label)

				var action_row = HBoxContainer.new()
				action_row.alignment = BoxContainer.ALIGNMENT_CENTER
				action_row.add_theme_constant_override("separation", 8)

				var manage_button = Button.new()
				manage_button.text = tr("UI_CHANGE_CHARACTER") if slot_index == 0 else tr("UI_MANAGE_CHARACTER")
				manage_button.disabled = not slot["bot_custom"]
				manage_button.pressed.connect(func(): _on_manage_bot(slot_index))
				action_row.add_child(manage_button)

				var room_manager = get_node_or_null("/root/RoomManager")
				var can_manage_bots: bool = not _is_online_room() or room_manager.is_host
				if slot_index != 0 and can_manage_bots:
					var remove_button = Button.new()
					remove_button.text = tr("UI_REMOVE_BOT")
					remove_button.pressed.connect(func(): _on_remove_bot(slot_index))
					action_row.add_child(remove_button)
				vbox.add_child(action_row)

		panel.add_child(vbox)
		slot_container.add_child(panel)

func _on_slot_option_selected(slot_index: int, selected_index: int, option_button: OptionButton) -> void:
	if slot_index == 0:
		return
	var game_state = get_node_or_null("/root/GameState")
	var slot = slot_data[slot_index]
	if selected_index == 0:
		slot["state"] = "empty"
		slot["slot_status"] = "open"
		if game_state != null and not _is_online_room():
			game_state.set_lobby_bot_source(slot_index, -1)
			game_state.set_lobby_slot_closed(slot_index, false)
		_save_lobby_state()
		_sync_online_bot_slots()
		_refresh_slots()
		return
	if selected_index == 1:
		slot["state"] = "empty"
		slot["slot_status"] = "closed"
		if game_state != null and not _is_online_room():
			game_state.set_lobby_slot_closed(slot_index, true)
		_save_lobby_state()
		_sync_online_bot_slots()
		_refresh_slots()
		return
	var selected_slot = int(option_button.get_item_metadata(selected_index))
	if selected_slot >= 0:
		_add_bot(slot_index, selected_slot)
		_refresh_slots()

func _get_available_bot_characters() -> Array:
	var manager = get_node_or_null("/root/CharacterManager")
	var game_state = get_node_or_null("/root/GameState")
	if manager == null:
		return []

	var used_slots := _used_bot_sources()
	if game_state != null and game_state.selected_character_slot >= 0:
		if not used_slots.has(game_state.selected_character_slot):
			used_slots.append(game_state.selected_character_slot)

	var available: Array = []
	for index in range(manager.MAX_SLOTS):
		var data = manager.get_character(index)
		if data != null and data.get("name", "") != "" and not (index in used_slots):
			available.append({"slot": index, "data": data})
	return available

## Perfiles que ya ocupan una ranura de bot en el lobby visible. Se lee de
## `slot_data` para que la comprobación valga en modo local y en una sala
## online, donde los bots del anfitrión viven en `RoomManager.party_slots`.
func _used_bot_sources() -> Array:
	var used: Array = []
	for party_slot_index in range(1, slot_data.size()):
		var slot: Dictionary = slot_data[party_slot_index]
		if str(slot.get("state", "")) != "bot":
			continue
		var source_slot := int(slot.get("bot_source_slot", -1))
		if source_slot >= 0:
			used.append(source_slot)
	return used

func _add_bot(slot_index: int, source_slot: int = -1) -> void:
	if slot_index == 0:
		return
	var game_state = get_node_or_null("/root/GameState")
	var manager = get_node_or_null("/root/CharacterManager")

	if source_slot >= 0 and source_slot in _used_bot_sources():
		print("Personaje ya añadido al lobby.")
		return

	var slot = slot_data[slot_index]
	if source_slot >= 0 and manager != null:
		var data = manager.get_character(source_slot)
		if data != null:
			slot_data[slot_index] = _make_bot_slot_data(source_slot, data)
			if game_state != null and not _is_online_room():
				game_state.set_lobby_bot_source(slot_index, source_slot)
			_save_lobby_state()
			_sync_online_bot_slots()
			return

	# Respaldo para perfiles ausentes: bot prediseñado sin perfil asociado. No
	# se persiste, porque no hay un personaje guardado que restaurar.
	var selected_name = tr("UI_GUARD") if game_state == null else game_state.selected_character_name
	var preset = preset_bots[slot_index % preset_bots.size()]
	if game_state != null and not _is_online_room():
		game_state.set_lobby_bot_source(slot_index, -1)
		game_state.set_lobby_slot_closed(slot_index, false)
	if game_state != null and game_state.selected_character_slot >= 0 and selected_name != "":
		slot["bot_name"] = selected_name
		slot.erase("bot_name_key")
		slot["bot_role_key"] = "UI_ROLE_PLAYER_ALLY"
		slot["bot_stats"] = {"health": 90, "resistance": 10, "power": 8}
		slot["bot_custom"] = true
	else:
		slot["bot_name_key"] = preset["name_key"]
		slot["bot_name"] = ""
		slot["bot_role_key"] = preset["role_key"]
		slot["bot_stats"] = preset["stats"]
		slot["bot_custom"] = false
	slot["state"] = "bot"
	slot["slot_status"] = "bot"
	_save_lobby_state()
	_sync_online_bot_slots()

func _sync_online_bot_slots() -> void:
	var room_manager = get_node_or_null("/root/RoomManager")
	if not _is_online_room() or not room_manager.is_host:
		return
	var bot_profiles: Array[Dictionary] = []
	for party_slot_index in range(1, mini(slot_data.size(), room_manager.room_capacity)):
		var slot: Dictionary = slot_data[party_slot_index]
		if str(slot.get("state", "")) != "bot":
			continue
		var source_slot := int(slot.get("bot_source_slot", -1))
		var manager = get_node_or_null("/root/CharacterManager")
		if manager == null:
			continue
		var character_data = manager.get_character(source_slot)
		if character_data == null:
			continue
		bot_profiles.append({
			"party_slot": party_slot_index,
			"source_slot": source_slot,
			"character_data": TalentCatalog.effective_stats(character_data),
		})
	room_manager.set_lobby_bots(bot_profiles)

func _on_manage_bot(slot_index: int) -> void:
	var slot = slot_data[slot_index]
	var game_state = get_node_or_null("/root/GameState")
	if slot_index == 0:
		if game_state != null:
			game_state.managed_character_slot = -1
		get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")
		return
	if not slot["bot_custom"]:
		print("Este bot es prediseñado y no puede modificarse.")
		return
	var source_slot := int(slot.get("bot_source_slot", -1))
	if source_slot < 0:
		push_error("No se puede administrar el bot '%s': no tiene perfil asociado." % slot.get("bot_name", ""))
		return
	if game_state != null:
		game_state.managed_character_slot = source_slot
	print("Administrar personaje del bot: %s" % slot["bot_name"])
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSheet.tscn")

func _on_remove_bot(slot_index: int) -> void:
	if slot_index == 0:
		return
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_online_room() and not room_manager.is_host:
		return
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and not _is_online_room():
		game_state.set_lobby_bot_source(slot_index, -1)
		game_state.set_lobby_slot_closed(slot_index, false)
	slot_data[slot_index] = {
		"state": "empty",
		"slot_status": "open",
		"bot_name": "",
		"bot_role_key": "",
		"bot_stats": {},
		"bot_custom": false,
		"is_room_creator": false,
	}
	_save_lobby_state()
	_sync_online_bot_slots()
	_refresh_slots()

func _on_character_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.managed_character_slot = -1
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSheet.tscn")

func _on_inventory_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Gameplay/Inventory.tscn")

func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Gameplay/Shop.tscn")

func _on_ready_pressed() -> void:
	if _require_root_talent():
		return
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_online_room():
		if not multiplayer.is_server():
			room_manager.set_local_ready(true)
			ready_button.disabled = true
			ready_button.text = tr("UI_WAITING_FOR_HOST")
			return
		room_manager.set_local_ready(true)
	_start_selected_mission()

func _on_campaign_pressed() -> void:
	if _require_root_talent():
		return
	get_tree().change_scene_to_file("res://scenes/Campaign/MissionsBoard.tscn")

## El primer punto de talento es obligatorio: entrega el equipo inicial.
func _require_root_talent() -> bool:
	if TalentCatalog.has_root(RpgScreenStyle.get_selected_character()):
		return false
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSheet.tscn")
	return true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_online_room():
		room_manager.leave_room()
		get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")

func _on_room_players_changed() -> void:
	_init_slots()
	_refresh_slots()
	_apply_language_labels()

func _update_mission_text() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		return
	var campaign := CampaignCatalogSystem.get_campaign(game_state.selected_campaign_id)
	if campaign == null:
		campaign = CampaignCatalogSystem.get_default_campaign()
	var mission_id := StringName(str(game_state.selected_mission_id))
	if campaign != null and not campaign.missions.is_empty() and not campaign.has_mission(mission_id):
		mission_id = campaign.missions[0]
	var mission := CampaignCatalogSystem.get_mission(mission_id)
	var difficulty := DifficultyCatalogSystem.get_difficulty(
		StringName(DifficultyCatalogSystem.normalize_id(str(game_state.selected_difficulty_id)))
	)
	var lines: Array[String] = [
		tr("UI_TEAM_SIZE"),
		tr("UI_CAMPAIGN_NAME") % CampaignCatalogSystem.campaign_name(campaign),
		tr("UI_MISSION_NAME") % CampaignCatalogSystem.mission_name(mission),
		tr("UI_DIFFICULTY_SELECTED") % DifficultyCatalogSystem.difficulty_name(difficulty),
		tr("UI_PREPARATION_READY"),
	]
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_online_room():
		var connection_hint: String = room_manager.get_connection_hint()
		if not connection_hint.is_empty():
			lines.append(connection_hint)
	mission_text.text = "\n".join(lines)

func _is_online_room() -> bool:
	var game_state = get_node_or_null("/root/GameState")
	var room_manager = get_node_or_null("/root/RoomManager")
	return (
		game_state != null
		and game_state.current_mode == "multiplayer"
		and room_manager != null
		and room_manager.is_session_active()
	)

func _format_bot_stats(stats: Dictionary) -> String:
	var lines: Array[String] = []
	var stat_keys: Array[String] = ["health", "mana", "energy", "shield", "resistance", "power", "agility"]
	var translation_keys: Dictionary = {
		"health": "UI_STAT_HEALTH",
		"mana": "UI_STAT_MANA",
		"energy": "UI_STAT_ENERGY",
		"shield": "UI_STAT_SHIELD",
		"resistance": "UI_STAT_RESISTANCE",
		"power": "UI_STAT_POWER",
		"agility": "UI_STAT_AGILITY",
	}
	for stat_key in stat_keys:
		if stats.has(stat_key):
			lines.append(tr(translation_keys[stat_key]) % stats[stat_key])
	return "\n".join(lines)

func _archetype_translation_key(archetype: String) -> String:
	match archetype.to_lower():
		"físico", "fisico", "physical":
			return "UI_ARCHETYPE_PHYSICAL"
		"mágico", "magico", "magical":
			return "UI_ARCHETYPE_MAGICAL"
	return "UI_ROLE_PLAYER_ALLY"

func _localized_archetype(archetype: String) -> String:
	return tr(_archetype_translation_key(archetype))

func _start_selected_mission() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("Cannot start campaign: GameState autoload is unavailable.")
		return
	var campaign := CampaignCatalogSystem.get_campaign(game_state.selected_campaign_id)
	if campaign == null:
		campaign = CampaignCatalogSystem.get_default_campaign()
	if campaign == null:
		push_error("Cannot start campaign: no campaign resources are available.")
		return
	var mission_id := StringName(str(game_state.selected_mission_id))
	if not campaign.has_mission(mission_id):
		mission_id = campaign.missions[0]
	if not CampaignRouterSystem.start_campaign(game_state, campaign.id, mission_id):
		push_error("Cannot start campaign '%s' at mission '%s'." % [campaign.id, mission_id])
		return
	game_state.selected_campaign_id = campaign.id
	game_state.selected_mission_id = String(mission_id)
	var mission = CampaignRouterSystem.get_current_mission(game_state)
	if mission == null or mission.scene == null:
		push_error("Campaign '%s' has no valid scene for mission '%s'." % [
			game_state.active_campaign_id,
			mission_id,
		])
		return
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_online_room():
		if not room_manager.is_host:
			return
		if not room_manager.all_players_ready():
			mission_text.text += "\n%s" % tr("UI_WAITING_FOR_PLAYERS")
			return
		if not room_manager.start_mission(
			mission.scene.resource_path,
			String(mission.id),
			CampaignCatalogSystem.mission_name(mission)
		):
			push_error("Cannot start network mission: RoomManager rejected the host request.")
		return
	get_tree().change_scene_to_packed(mission.scene)
