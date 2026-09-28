extends Control

const MAX_SLOTS: int = 4

@onready var slot_container: HBoxContainer = %SlotContainer
@onready var back_button: Button = %BackButton
@onready var title_label: Label = %Title

var characters: Array = []

func _ready() -> void:
	var game_state = get_node_or_null("/root/GameState")
	refresh_characters()
	if game_state != null and game_state.current_mode == "multiplayer":
		title_label.text = "Selecciona tu personaje para el grupo"
	else:
		title_label.text = "Selecciona tu personaje"
	build_slots()
	back_button.pressed.connect(_on_back_pressed)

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
		slot_label.text = "Slot %d" % (index + 1)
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
			empty_label.text = "Crear personaje"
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
			portrait_label.text = data.get("race", "Humano").capitalize()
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
			race_label.text = "Raza: %s" % data.get("race", "Humano").capitalize()
			vbox.add_child(race_label)

			var archetype_label = Label.new()
			archetype_label.text = "Arquetipo: %s" % data.get("archetype", "Físico").capitalize()
			vbox.add_child(archetype_label)

			var stat_label = Label.new()
			stat_label.text = "Res: %s  Poder: %s  Agi: %s" % [str(data.get("resistance", 10)), str(data.get("power", 10)), str(data.get("agility", 10))]
			stat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vbox.add_child(stat_label)

			var select_button = Button.new()
			select_button.text = "Seleccionar"
			select_button.pressed.connect(func(): _on_slot_selected(index))
			vbox.add_child(select_button)

			var delete_button = Button.new()
			delete_button.text = "Eliminar"
			delete_button.pressed.connect(func(): _on_delete_slot(index))
			vbox.add_child(delete_button)

		panel.add_child(vbox)
		slot_container.add_child(panel)

func _on_create_in_slot(slot_index: int) -> void:
	print("Crear personaje en slot %d" % (slot_index + 1))
	get_tree().change_scene_to_file("res://scenes/Character/CharacterCreation.tscn")

func _on_slot_selected(slot_index: int) -> void:
	var data = characters[slot_index]
	var game_state = get_node_or_null("/root/GameState")
	if data != null and game_state != null:
		game_state.selected_character_name = data.get("name", "Personaje")
		game_state.selected_character_slot = slot_index
		print("Seleccionado el personaje del slot %d: %s" % [(slot_index + 1), game_state.selected_character_name])
	else:
		print("Seleccionado el personaje del slot %d" % (slot_index + 1))
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")

func _on_delete_slot(slot_index: int) -> void:
	var manager = get_node_or_null("/root/CharacterManager")
	if manager != null:
		manager.delete_character(slot_index)
	refresh_characters()
	build_slots()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and game_state.current_mode == "multiplayer":
		get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/Menu/MainMenu.tscn")
