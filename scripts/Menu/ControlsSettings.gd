extends Control

@onready var controls_container: VBoxContainer = %ControlsContainer
@onready var reset_button: Button = %ResetControlsButton
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title

var action_names: Array[Dictionary] = []
var waiting_for_key: String = ""

func _ready() -> void:
	_setup_action_names()
	_setup_default_actions()
	_build_controls_list()
	reset_button.pressed.connect(_on_reset_pressed)
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	_build_controls_list()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_CONTROLS")
	reset_button.text = tr("UI_RESET_CONTROLS")
	back_button.text = tr("UI_BACK")

func _setup_action_names() -> void:
	action_names = [
		{"label_key": "UI_ACTION_MOVE_LEFT", "action": "move_left", "default": KEY_A},
		{"label_key": "UI_ACTION_MOVE_RIGHT", "action": "move_right", "default": KEY_D},
		{"label_key": "UI_ACTION_MOVE_FORWARD", "action": "move_forward", "default": KEY_W},
		{"label_key": "UI_ACTION_MOVE_BACK", "action": "move_back", "default": KEY_S},
		{"label_key": "UI_ACTION_INTERACT", "action": "interact", "default": KEY_E},
		{"label_key": "UI_ACTION_SWAP_WEAPON", "action": "swap_weapon", "default": KEY_Q},
		{"label_key": "UI_ACTION_MICROPHONE", "action": "toggle_microphone", "default": KEY_C},
		{"label_key": "UI_ACTION_INVENTORY", "action": "open_inventory", "default": KEY_I},
		{"label_key": "UI_ACTION_SKILLS", "action": "open_skills", "default": KEY_H},
		{"label_key": "UI_ACTION_QUICK_SLOT_1", "action": "quick_slot_1", "default": KEY_1},
		{"label_key": "UI_ACTION_QUICK_SLOT_2", "action": "quick_slot_2", "default": KEY_2},
		{"label_key": "UI_ACTION_QUICK_SLOT_3", "action": "quick_slot_3", "default": KEY_3},
		{"label_key": "UI_ACTION_QUICK_SLOT_4", "action": "quick_slot_4", "default": KEY_4},
		{"label_key": "UI_ACTION_QUICK_PING", "action": "ping_quick", "default": KEY_Z},
		{"label_key": "UI_ACTION_SKILL_1", "action": "skill_1", "default": KEY_R},
		{"label_key": "UI_ACTION_SKILL_2", "action": "skill_2", "default": KEY_F},
		{"label_key": "UI_ACTION_SKILL_3", "action": "skill_3", "default": KEY_V},
		{"label_key": "UI_ACTION_SKILL_4", "action": "skill_4", "default": KEY_X},
		{"label_key": "UI_ACTION_TEXT_CHAT", "action": "open_chat", "default": KEY_U},
		{"label_key": "UI_ACTION_PRIMARY_ATTACK", "action": "attack_primary", "default": MOUSE_BUTTON_LEFT},
		{"label_key": "UI_ACTION_PARRY_DEFEND", "action": "defend_parry", "default": MOUSE_BUTTON_RIGHT},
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
		label.text = tr(entry["label_key"])
		label.custom_minimum_size = Vector2(240, 0)
		row.add_child(label)

		var button = Button.new()
		button.custom_minimum_size = Vector2(180, 36)
		button.set_meta("action_name", entry["action"])
		button.text = tr("UI_CONTROLS_PRESS_PROMPT") if entry["action"] == waiting_for_key else _get_action_key_name(entry["action"])
		button.pressed.connect(func(): _on_key_button_pressed(entry["action"], button))
		row.add_child(button)

		controls_container.add_child(row)

func _get_action_key_name(action_name: String) -> String:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		return game_state.get_input_binding_name(action_name)
	var events = InputMap.action_get_events(action_name)
	if events.is_empty():
		return tr("UI_CONTROLS_UNASSIGNED")
	var event = events[0]
	if event is InputEventKey:
		return OS.get_keycode_string(event.keycode)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			return tr("UI_CONTROLS_LEFT_CLICK")
		if event.button_index == MOUSE_BUTTON_RIGHT:
			return tr("UI_CONTROLS_RIGHT_CLICK")
		return tr("UI_CONTROLS_MOUSE")
	return tr("UI_CONTROLS_UNASSIGNED")

func _on_key_button_pressed(action_name: String, button: Button) -> void:
	waiting_for_key = action_name
	button.text = tr("UI_CONTROLS_PRESS_PROMPT")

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
			game_state.save_settings()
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
			game_state.save_settings()
		else:
			InputMap.action_erase_events(action_name)
			InputMap.action_add_event(action_name, event)
		_update_button_text(action_name)

func _update_button_text(action_name: String) -> void:
	for child in controls_container.get_children():
		if child is HBoxContainer:
			var button = child.get_child(1) as Button
			if str(button.get_meta("action_name", "")) == action_name:
				button.text = _get_action_key_name(action_name)
				return

func _on_reset_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.reset_input_bindings()
		game_state.save_settings()
	else:
		for entry in action_names:
			if not InputMap.has_action(entry["action"]):
				InputMap.add_action(entry["action"])
			InputMap.action_erase_events(entry["action"])
			var event = _create_event_for_default(entry["default"])
			InputMap.action_add_event(entry["action"], event)
	_build_controls_list()

func _on_back_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.save_settings()
	get_tree().change_scene_to_file("res://scenes/Settings/Settings.tscn")
