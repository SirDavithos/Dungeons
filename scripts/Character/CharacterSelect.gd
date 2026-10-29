extends Control

const MAX_SLOTS: int = 4

@onready var slot_container: HBoxContainer = %SlotContainer
@onready var back_button: Button = %BackButton
@onready var restore_defaults_button: Button = %RestoreDefaultsButton
@onready var title_label: Label = %Title

var characters: Array = []
var restore_defaults_dialog: ConfirmationDialog

func _ready() -> void:
	refresh_characters()
	back_button.pressed.connect(_on_back_pressed)
	restore_defaults_button.pressed.connect(_on_restore_defaults_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	call_deferred("_focus_first_slot")

func _apply_language_labels() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and game_state.current_mode == "multiplayer":
		title_label.text = tr("UI_SELECT_CHARACTER_MULTIPLAYER")
	else:
		title_label.text = tr("UI_SELECT_CHARACTER")
	back_button.text = tr("UI_BACK")
	restore_defaults_button.text = tr("UI_RESTORE_DEFAULT_DATA")
	restore_defaults_button.visible = game_state == null or game_state.current_mode != "multiplayer"
	build_slots()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()

func refresh_characters() -> void:
	characters.clear()
	for index in range(MAX_SLOTS):
		var manager = get_node_or_null("/root/CharacterManager")
		if manager != null:
			var data = manager.get_character(index)
			characters.append(data)
		else:
			characters.append(null)

func build_slots() -> void:
	refresh_characters()
	for child in slot_container.get_children():
		child.queue_free()

	for index in range(MAX_SLOTS):
		var panel = PanelContainer.new()
		panel.custom_minimum_size = Vector2(220, 520)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

		var vbox = VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.add_theme_constant_override("separation", 10)

		var slot_label = Label.new()
		slot_label.text = tr("UI_SLOT_NUMBER") % (index + 1)
		slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(slot_label)

		var data = characters[index]
		if data == null:
			var plus_button = Button.new()
			plus_button.text = "+"
			plus_button.custom_minimum_size = Vector2(0, 180)
			plus_button.add_theme_font_size_override("font_size", 72)
			plus_button.pressed.connect(func(): _on_create_in_slot(index))
			vbox.add_child(plus_button)

			var empty_label = Label.new()
			empty_label.text = tr("UI_CREATE_CHARACTER")
			empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(empty_label)
		else:
			var portrait = Panel.new()
			portrait.custom_minimum_size = Vector2(0, 180)
			portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var race_color = Color(0.5, 0.5, 0.5)
			var race_name = str(data.get("race", "humano")).to_lower()
			if race_name == "elfo":
				race_color = Color(0.18, 0.85, 0.4)
			elif race_name == "humano":
				race_color = Color(0.2, 0.5, 1.0)
			elif race_name == "enano":
				race_color = Color(0.45, 0.28, 0.14)
			portrait.modulate = race_color
			var portrait_label = Label.new()
			portrait_label.text = _localized_race(str(data.get("race", "humano")))
			portrait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			portrait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			portrait_label.set_anchors_preset(Control.PRESET_FULL_RECT)
			portrait.add_child(portrait_label)
			vbox.add_child(portrait)

			var character_name = Label.new()
			character_name.text = data.get("name", "Personaje")
			character_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			character_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vbox.add_child(character_name)

			var race_label = Label.new()
			race_label.text = tr("UI_CHARACTER_RACE") % _localized_race(str(data.get("race", "humano")))
			vbox.add_child(race_label)

			var archetype_label = Label.new()
			archetype_label.text = tr("UI_CHARACTER_ARCHETYPE") % _localized_archetype(str(data.get("archetype", "físico")))
			vbox.add_child(archetype_label)

			var stat_label = Label.new()
			var stats := TalentCatalog.effective_stats(data)
			stat_label.text = tr("UI_CHARACTER_STATS") % [
				str(stats.get("resistance", 10)),
				str(stats.get("power", 10)),
				str(stats.get("agility", 10)),
			]
			stat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vbox.add_child(stat_label)

			var select_button = Button.new()
			select_button.text = tr("UI_SELECT")
			select_button.pressed.connect(func(): _on_slot_selected(index))
			vbox.add_child(select_button)

			var delete_button = Button.new()
			delete_button.text = tr("UI_DELETE")
			delete_button.pressed.connect(func(): _on_delete_slot(index))
			vbox.add_child(delete_button)

		panel.add_child(vbox)
		slot_container.add_child(panel)

func _localized_race(race: String) -> String:
	match race.to_lower():
		"humano", "human":
			return tr("UI_RACE_HUMAN")
		"elfo", "elf":
			return tr("UI_RACE_ELF")
		"enano", "dwarf":
			return tr("UI_RACE_DWARF")
	return race.capitalize()

func _localized_archetype(archetype: String) -> String:
	match archetype.to_lower():
		"físico", "fisico", "physical":
			return tr("UI_ARCHETYPE_PHYSICAL")
		"mágico", "magico", "magical":
			return tr("UI_ARCHETYPE_MAGICAL")
	return archetype.capitalize()

func _on_create_in_slot(slot_index: int) -> void:
	print(tr("UI_CREATE_CHARACTER_IN_SLOT") % (slot_index + 1))
	get_tree().change_scene_to_file("res://scenes/Character/CharacterCreation.tscn")

func _on_slot_selected(slot_index: int) -> void:
	var data = characters[slot_index]
	var game_state = get_node_or_null("/root/GameState")
	if data != null and game_state != null:
		var previous_slot = game_state.selected_character_slot
		var previous_name = game_state.selected_character_name
		var previous_bot_slots = game_state.lobby_bot_slots.duplicate()
		var previous_closed_slots = game_state.lobby_closed_slots.duplicate()
		game_state.selected_character_name = data.get("name", "Personaje")
		game_state.selected_character_slot = slot_index
		game_state.managed_character_slot = -1
		game_state.reset_lobby_slots()
		var inventory_controller = get_node_or_null("/root/InventoryController")
		if inventory_controller != null and not inventory_controller.activate_character(slot_index):
			game_state.selected_character_slot = previous_slot
			game_state.selected_character_name = previous_name
			game_state.lobby_bot_slots = previous_bot_slots
			game_state.lobby_closed_slots = previous_closed_slots
			return
		game_state.save_game_progress()
		print("Seleccionado el personaje del slot %d: %s" % [(slot_index + 1), game_state.selected_character_name])
		var room_manager = get_node_or_null("/root/RoomManager")
		if game_state.current_mode == "multiplayer" and room_manager != null:
			room_manager.update_local_player(slot_index, game_state.selected_character_name, data)
		if not TalentCatalog.has_root(data):
			get_tree().change_scene_to_file("res://scenes/Character/CharacterSheet.tscn")
			return
	else:
		print("Seleccionado el personaje del slot %d" % (slot_index + 1))
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")

func _on_delete_slot(slot_index: int) -> void:
	var manager = get_node_or_null("/root/CharacterManager")
	var inventory_controller = get_node_or_null("/root/InventoryController")
	if inventory_controller != null and inventory_controller.active_character_slot == slot_index:
		inventory_controller.reset_to_initial_inventory()
	if manager != null:
		manager.delete_character(slot_index)
	refresh_characters()
	build_slots()
	call_deferred("_focus_first_slot")

func _on_restore_defaults_pressed() -> void:
	if restore_defaults_dialog == null:
		restore_defaults_dialog = ConfirmationDialog.new()
		restore_defaults_dialog.confirmed.connect(_restore_initial_data)
		add_child(restore_defaults_dialog)
	restore_defaults_dialog.title = tr("UI_RESTORE_DEFAULT_DATA")
	restore_defaults_dialog.dialog_text = tr("UI_RESTORE_DEFAULT_DATA_CONFIRM")
	restore_defaults_dialog.ok_button_text = tr("UI_RESTORE")
	restore_defaults_dialog.popup_centered()

func _restore_initial_data() -> void:
	var manager = get_node_or_null("/root/CharacterManager")
	var game_state = get_node_or_null("/root/GameState")
	var inventory_controller = get_node_or_null("/root/InventoryController")
	if manager == null or game_state == null or inventory_controller == null:
		push_error("Cannot restore initial data: a required autoload is unavailable.")
		return
	manager.restore_initial_data()
	game_state.restore_initial_game_data()
	inventory_controller.reset_to_initial_inventory()
	if not inventory_controller.activate_character(game_state.selected_character_slot):
		return
	refresh_characters()
	build_slots()
	call_deferred("_focus_first_slot")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and game_state.current_mode == "multiplayer":
		var room_manager = get_node_or_null("/root/RoomManager")
		if room_manager != null:
			room_manager.leave_room()
		get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/Menu/MainMenu.tscn")

func _focus_first_slot() -> void:
	for node in slot_container.find_children("*", "Button", true, false):
		if node is Button and not node.is_queued_for_deletion() and node.is_visible_in_tree():
			node.grab_focus()
			return
	back_button.grab_focus()
