extends Control

@onready var controls_container: VBoxContainer = %ControlsContainer
@onready var reset_button: Button = %ResetControlsButton
@onready var back_button: Button = %BackButton

var action_names: Array = []
var waiting_for_key: String = ""

func _ready() -> void:
	_update_action_names_for_language()
	_setup_default_actions()
	_build_controls_list()
	reset_button.pressed.connect(_on_reset_pressed)
	back_button.pressed.connect(_on_back_pressed)

func _update_action_names_for_language() -> void:
	var game_state = get_node_or_null("/root/GameState")
	var selected_language: String = "Español"
	if game_state != null and game_state.language in ["Español", "English"]:
		selected_language = game_state.language

	if selected_language == "English":
		action_names = [
			{"label": "Move left", "action": "move_left", "default": KEY_A},
			{"label": "Move right", "action": "move_right", "default": KEY_D},
			{"label": "Move forward", "action": "move_forward", "default": KEY_W},
			{"label": "Move back", "action": "move_back", "default": KEY_S},
			{"label": "Interact", "action": "interact", "default": KEY_E},
			{"label": "Swap weapon", "action": "swap_weapon", "default": KEY_Q},
			{"label": "Microphone", "action": "toggle_microphone", "default": KEY_C},
			{"label": "Inventory", "action": "open_inventory", "default": KEY_I},
			{"label": "Skills", "action": "open_skills", "default": KEY_H},
			{"label": "Quick slot 1", "action": "quick_slot_1", "default": KEY_1},
			{"label": "Quick slot 2", "action": "quick_slot_2", "default": KEY_2},
			{"label": "Quick slot 3", "action": "quick_slot_3", "default": KEY_3},
			{"label": "Quick slot 4", "action": "quick_slot_4", "default": KEY_4},
			{"label": "Quick ping", "action": "ping_quick", "default": KEY_Z},
			{"label": "First skill", "action": "skill_1", "default": KEY_R},
			{"label": "Second skill", "action": "skill_2", "default": KEY_F},
			{"label": "Third skill", "action": "skill_3", "default": KEY_V},
			{"label": "Fourth skill", "action": "skill_4", "default": KEY_X},
			{"label": "Text chat", "action": "open_chat", "default": KEY_U},
			{"label": "Primary attack", "action": "attack_primary", "default": MOUSE_BUTTON_LEFT},
			{"label": "Parry / defend", "action": "defend_parry", "default": MOUSE_BUTTON_RIGHT},
		]
	else:
		action_names = [
			{"label": "Movimiento izquierda", "action": "move_left", "default": KEY_A},
			{"label": "Movimiento derecha", "action": "move_right", "default": KEY_D},
			{"label": "Movimiento adelante", "action": "move_forward", "default": KEY_W},
			{"label": "Movimiento atrás", "action": "move_back", "default": KEY_S},
			{"label": "Interactuar", "action": "interact", "default": KEY_E},
			{"label": "Cambiar arma", "action": "swap_weapon", "default": KEY_Q},
			{"label": "Micrófono", "action": "toggle_microphone", "default": KEY_C},
			{"label": "Inventario", "action": "open_inventory", "default": KEY_I},
			{"label": "Habilidades", "action": "open_skills", "default": KEY_H},
			{"label": "Slot rápido 1", "action": "quick_slot_1", "default": KEY_1},
			{"label": "Slot rápido 2", "action": "quick_slot_2", "default": KEY_2},
			{"label": "Slot rápido 3", "action": "quick_slot_3", "default": KEY_3},
			{"label": "Slot rápido 4", "action": "quick_slot_4", "default": KEY_4},
			{"label": "Ping rápido", "action": "ping_quick", "default": KEY_Z},
			{"label": "Primera habilidad", "action": "skill_1", "default": KEY_R},
			{"label": "Segunda habilidad", "action": "skill_2", "default": KEY_F},
			{"label": "Tercera habilidad", "action": "skill_3", "default": KEY_V},
			{"label": "Cuarta habilidad", "action": "skill_4", "default": KEY_X},
			{"label": "Chat de texto", "action": "open_chat", "default": KEY_U},
			{"label": "Ataque principal", "action": "attack_primary", "default": MOUSE_BUTTON_LEFT},
			{"label": "Parry / defender", "action": "defend_parry", "default": MOUSE_BUTTON_RIGHT},
		]

func _create_event_for_default(value: Variant) -> InputEvent:
	if value == MOUSE_BUTTON_LEFT or value == MOUSE_BUTTON_RIGHT:
		var event = InputEventMouseButton.new()
		event.button_index = int(value)
		event.pressed = true
		return event
	var key_event = InputEventKey.new()
	key_event.physical_keycode = int(value)
	key_event.keycode = int(value)
	return key_event

func _setup_default_actions() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.apply_input_bindings()
		return

	for entry in action_names:
		if not InputMap.has_action(entry["action"]):
			InputMap.add_action(entry["action"])
		InputMap.action_erase_events(entry["action"])
		var event = _create_event_for_default(entry["default"])
		InputMap.action_add_event(entry["action"], event)

func _build_controls_list() -> void:
	for child in controls_container.get_children():
		child.queue_free()

	for entry in action_names:
		var row = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)

		var label = Label.new()
		label.text = entry["label"]
		label.custom_minimum_size = Vector2(240, 0)
		row.add_child(label)

		var button = Button.new()
		button.custom_minimum_size = Vector2(180, 36)
		button.text = _get_action_key_name(entry["action"])
		button.pressed.connect(func(): _on_key_button_pressed(entry["action"], button))
		row.add_child(button)

		controls_container.add_child(row)

func _get_action_key_name(action_name: String) -> String:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		return game_state.get_input_binding_name(action_name)
	var events = InputMap.action_get_events(action_name)
	if events.is_empty():
		return "Sin asignar"
	var event = events[0]
	if event is InputEventKey:
		return OS.get_keycode_string(event.keycode)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			return "Click izquierdo" if get_node_or_null("/root/GameState") == null or get_node_or_null("/root/GameState").language == "Español" else "Left Click"
		if event.button_index == MOUSE_BUTTON_RIGHT:
			return "Click derecho" if get_node_or_null("/root/GameState") == null or get_node_or_null("/root/GameState").language == "Español" else "Right Click"
		return "Ratón" if get_node_or_null("/root/GameState") == null or get_node_or_null("/root/GameState").language == "Español" else "Mouse"
	return "Sin asignar"

func _on_key_button_pressed(action_name: String, button: Button) -> void:
	waiting_for_key = action_name
	var game_state = get_node_or_null("/root/GameState")
	var prompt = "Pulsa una tecla o click..." if game_state == null or game_state.language == "Español" else "Press a key or click..."
	button.text = prompt

func _unhandled_input(event: InputEvent) -> void:
	if waiting_for_key == "":
		if event.is_action_pressed("ui_cancel"):
			_on_back_pressed()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var action_name = waiting_for_key
		waiting_for_key = ""
		var game_state = get_node_or_null("/root/GameState")
		if game_state != null:
			game_state.set_input_binding_from_event(action_name, event)
		else:
			InputMap.action_erase_events(action_name)
			InputMap.action_add_event(action_name, event)
		_update_button_text(action_name)
	elif event is InputEventMouseButton and event.pressed:
		var action_name = waiting_for_key
		waiting_for_key = ""
		var game_state = get_node_or_null("/root/GameState")
		if game_state != null:
			game_state.set_input_binding_from_event(action_name, event)
		else:
			InputMap.action_erase_events(action_name)
			InputMap.action_add_event(action_name, event)
		_update_button_text(action_name)

func _update_button_text(action_name: String) -> void:
	for child in controls_container.get_children():
		if child is HBoxContainer:
			var button = child.get_child(1)
			var label = child.get_child(0)
			if label.text == "":
				continue
			var row_action = ""
			for entry in action_names:
				if entry["label"] == label.text:
					row_action = entry["action"]
					break
			if row_action == action_name:
				button.text = _get_action_key_name(action_name)
				return

func _on_reset_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.reset_input_bindings()
	else:
		for entry in action_names:
			if not InputMap.has_action(entry["action"]):
				InputMap.add_action(entry["action"])
			InputMap.action_erase_events(entry["action"])
			var event = _create_event_for_default(entry["default"])
			InputMap.action_add_event(entry["action"], event)
	_build_controls_list()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Settings/Settings.tscn")
