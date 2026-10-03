extends Control

const CampaignRouterResource = preload("res://scripts/Campaign/CampaignRouter.gd")

@onready var title_label: Label = $Margin/VBox/Title
@onready var character_button: Button = %CharacterButton
@onready var inventory_button: Button = %InventoryButton
@onready var shop_button: Button = %ShopButton
@onready var ready_button: Button = %ReadyButton
@onready var mission_button: Button = %MissionButton
@onready var back_button: Button = %BackButton
@onready var slot_container: HBoxContainer = %SlotContainer
@onready var mission_text: Label = $Margin/VBox/MissionInfo/MissionText

var slot_data: Array = []
var preset_bots: Array = [
	{"name": "Guardian", "role": "Tanque", "stats": "Vida 110\nEscudo 75\nRes 12"},
	{"name": "Mago", "role": "Arcano", "stats": "Mana 120\nPoder 14\nEnergía 90"},
	{"name": "Ranger", "role": "Sigilo", "stats": "Agilidad 14\nPoder 12\nEnergía 100"},
	{"name": "Paladin", "role": "Defensa", "stats": "Vida 100\nRes 15\nPoder 10"},
]

func _ready() -> void:
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_music"):
		audio_manager.play_music("res://extras/music/th06_01.wav")
		
	_init_slots()
	title_label.custom_minimum_size = Vector2(0, 30)
	title_label.add_theme_font_size_override("font_size", 28)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_setup_action_buttons()
	character_button.pressed.connect(_on_character_pressed)
	inventory_button.pressed.connect(_on_inventory_pressed)
	shop_button.pressed.connect(_on_shop_pressed)
	ready_button.pressed.connect(_on_ready_pressed)
	mission_button.pressed.connect(_on_mission_pressed)
	back_button.pressed.connect(_on_back_pressed)
	_refresh_slots()
	_update_mission_text()
	character_button.grab_focus()

func _setup_action_buttons() -> void:
	var actions: Array[Button] = [character_button, inventory_button, shop_button, mission_button, ready_button, back_button]
	for button in actions:
		button.custom_minimum_size = Vector2(120, 54)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = false
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _init_slots() -> void:
	slot_data.clear()
	var game_state = get_node_or_null("/root/GameState")
	var host_name = "Tu personaje"
	if game_state != null and game_state.selected_character_name != "":
		host_name = game_state.selected_character_name

	for index in range(4):
		if index == 0:
			slot_data.append({
				"state": "player",
				"status": "Jugador",
				"bot_name": host_name,
				"bot_role": "Líder del grupo",
				"bot_stats": "Vida 100\nMana 80\nPoder 10",
				"bot_custom": true,
				"slot_label": "Creador de la sala",
			})
		else:
			slot_data.append({
				"state": "empty",
				"status": "Abierto",
				"bot_name": "",
				"bot_role": "",
				"bot_stats": "",
				"bot_custom": false,
				"slot_label": "Slot %d" % (index + 1),
			})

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
		title.text = slot["slot_label"]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 22)
		vbox.add_child(title)

		var status_label = Label.new()
		if slot["state"] == "player":
			status_label.text = "Jugador"
		elif slot["state"] == "empty":
			status_label.text = slot["status"]
		else:
			status_label.text = "Bot activo" if slot["bot_custom"] else "Bot prediseñado"
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_label.modulate = Color(0.8, 0.8, 1.0, 1.0)
		vbox.add_child(status_label)

		var portrait = Panel.new()
		portrait.custom_minimum_size = Vector2(0, 120)
		portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_child(portrait)

		if slot["state"] == "empty":
			var option_button = OptionButton.new()
			option_button.add_item("Abierto")
			option_button.add_item("Cerrado")
			var available = _get_available_bot_characters()
			for bot in available:
				var data = bot["data"]
				var race_name = String(data.get("race", "humano")).to_lower()
				var _race_color = Color(0.2, 0.5, 1.0)
				if race_name == "elfo":
					_race_color = Color(0.18, 0.85, 0.4)
				elif race_name == "enano":
					_race_color = Color(0.45, 0.28, 0.14)
				option_button.add_item("Bot: %s" % data.get("name", "Personaje"))
				option_button.set_item_metadata(option_button.item_count - 1, bot["slot"])
				option_button.set_item_icon(option_button.item_count - 1, null)
				option_button.set_item_tooltip(option_button.item_count - 1, "%s - %s" % [data.get("name", "Personaje"), data.get("archetype", "Físico")])
			option_button.selected = 0 if slot["status"] == "Abierto" else 1
			option_button.item_selected.connect(func(index: int): _on_slot_option_selected(slot_index, index, option_button))
			vbox.add_child(option_button)

			var info_label = Label.new()
			info_label.text = "Vacío"
			info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(info_label)
		else:
			var bot_name = Label.new()
			bot_name.text = slot["bot_name"]
			bot_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(bot_name)

			var bot_role = Label.new()
			bot_role.text = slot["bot_role"]
			bot_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(bot_role)

			var stats_label = Label.new()
			stats_label.text = slot["bot_stats"]
			stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vbox.add_child(stats_label)

			var action_row = HBoxContainer.new()
			action_row.alignment = BoxContainer.ALIGNMENT_CENTER
			action_row.add_theme_constant_override("separation", 8)

			var manage_button = Button.new()
			manage_button.text = "Cambiar personaje" if slot_index == 0 else "Administrar personaje"
			manage_button.disabled = slot_index != 0 and not slot["bot_custom"]
			manage_button.pressed.connect(func(): _on_manage_bot(slot_index))
			action_row.add_child(manage_button)

			if slot_index != 0:
				var remove_button = Button.new()
				remove_button.text = "Eliminar bot"
				remove_button.pressed.connect(func(): _on_remove_bot(slot_index))
				action_row.add_child(remove_button)
			vbox.add_child(action_row)

		panel.add_child(vbox)
		slot_container.add_child(panel)

func _on_slot_option_selected(slot_index: int, selected_index: int, option_button: OptionButton) -> void:
	if slot_index == 0:
		return
	var slot = slot_data[slot_index]
	if selected_index == 0:
		slot["state"] = "empty"
		slot["status"] = "Abierto"
		_refresh_slots()
		return
	if selected_index == 1:
		slot["state"] = "empty"
		slot["status"] = "Cerrado"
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
	
	var used_slots = []
	if game_state != null:
		used_slots = game_state.lobby_bot_slots
		if game_state.selected_character_slot >= 0:
			used_slots.append(game_state.selected_character_slot)

	var available: Array = []
	for index in range(manager.MAX_SLOTS):
		var data = manager.get_character(index)
		if data != null and data.get("name", "") != "" and not (index in used_slots):
			available.append({"slot": index, "data": data})
	return available

func _add_bot(slot_index: int, source_slot: int = -1) -> void:
	if slot_index == 0:
		return
	var game_state = get_node_or_null("/root/GameState")
	var manager = get_node_or_null("/root/CharacterManager")
	
	if game_state != null and source_slot >= 0 and source_slot in game_state.lobby_bot_slots:
		print("Personaje ya añadido al lobby.")
		return
		
	var selected_name = "Guardia" if game_state == null else game_state.selected_character_name
	var preset = preset_bots[slot_index % preset_bots.size()]

	var slot = slot_data[slot_index]
	if game_state != null:
		if game_state.lobby_bot_slots.size() < 4:
			while game_state.lobby_bot_slots.size() < 4:
				game_state.lobby_bot_slots.append(-1)
		if source_slot >= 0:
			game_state.lobby_bot_slots[slot_index - 1] = source_slot
		elif game_state.selected_character_slot >= 0:
			game_state.lobby_bot_slots[slot_index - 1] = game_state.selected_character_slot
		else:
			game_state.lobby_bot_slots[slot_index - 1] = -1

	if source_slot >= 0 and manager != null:
		var data = manager.get_character(source_slot)
		if data != null:
			slot["bot_name"] = data.get("name", "Personaje")
			slot["bot_role"] = data.get("archetype", "Aliado del jugador").capitalize()
			slot["bot_stats"] = "Vida %s\nRes %s\nPoder %s" % [str(data.get("max_health", 100)), str(data.get("resistance", 10)), str(data.get("power", 10))]
			slot["bot_custom"] = true
			slot["state"] = "bot"
			slot["status"] = "Bot"
			return
	if game_state != null and selected_name != "" and selected_name != "Personaje":
		slot["bot_name"] = selected_name
		slot["bot_role"] = "Aliado del jugador"
		slot["bot_stats"] = "Vida 90\nRes 10\nPoder 8"
		slot["bot_custom"] = true
	else:
		slot["bot_name"] = preset["name"]
		slot["bot_role"] = preset["role"]
		slot["bot_stats"] = preset["stats"]
		slot["bot_custom"] = false
	slot["state"] = "bot"
	slot["status"] = "Bot"

func _on_manage_bot(slot_index: int) -> void:
	var slot = slot_data[slot_index]
	if slot_index == 0:
		get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")
		return
	if not slot["bot_custom"]:
		print("Este bot es prediseñado y no puede modificarse.")
		return
	print("Administrar personaje del bot: %s" % slot["bot_name"])
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSheet.tscn")

func _on_remove_bot(slot_index: int) -> void:
	if slot_index == 0:
		return
	slot_data[slot_index] = {
		"state": "empty",
		"status": "Abierto",
		"bot_name": "",
		"bot_role": "",
		"bot_stats": "",
		"bot_custom": false,
		"slot_label": "Slot %d" % (slot_index + 1),
	}
	_refresh_slots()

func _on_character_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSheet.tscn")

func _on_inventory_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Gameplay/Inventory.tscn")

func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Gameplay/Shop.tscn")

func _on_ready_pressed() -> void:
	_start_selected_mission()

func _on_mission_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/MissionsBoard.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")

func _update_mission_text() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		return
	mission_text.text = "Equipo: 4 jugadores\nMisión: %s\nDificultad: seleccionada en el tablero\nPreparación: armadura y pociones listas" % game_state.selected_mission_name

func _start_selected_mission() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("GameState no está disponible para iniciar la campaña")
		return
	var mission = CampaignRouterResource.get_current_mission(game_state)
	if mission == null:
		if not CampaignRouterResource.start_campaign(game_state, &"last_bastion", StringName(game_state.selected_mission_id)):
			push_error("No se encontró un nivel válido para iniciar")
			return
		mission = CampaignRouterResource.get_current_mission(game_state)
	if mission == null or mission.scene == null:
		push_error("La definición del nivel no tiene una escena asignada")
		return
	get_tree().change_scene_to_packed(mission.scene)
