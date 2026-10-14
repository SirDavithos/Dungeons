extends Control

@onready var mission_one_button: Button = %MissionOneButton
@onready var mission_two_button: Button = %MissionTwoButton
@onready var mission_three_button: Button = %MissionThreeButton
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title

var selected_mission_id: String = "bastion"

func _ready() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		selected_mission_id = game_state.selected_mission_id
		_apply_selected_mission_style()
	mission_one_button.pressed.connect(_on_mission_one_pressed)
	mission_two_button.pressed.connect(_on_mission_two_pressed)
	mission_three_button.pressed.connect(_on_mission_three_pressed)
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	mission_one_button.grab_focus()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_MISSION_BOARD")
	mission_one_button.text = _mission_button_text("UI_MISSION_BASTION", "UI_DIFFICULTY_NORMAL", 200)
	mission_two_button.text = _mission_button_text("UI_MISSION_GHAROK", "UI_DIFFICULTY_HIGH", 350)
	mission_three_button.text = _mission_button_text("UI_MISSION_TEMPLE", "UI_DIFFICULTY_EPIC", 600)
	back_button.text = tr("UI_BACK")

func _mission_button_text(mission_key: String, difficulty_key: String, reward: int) -> String:
	return "%s\n%s\n%s" % [
		tr(mission_key),
		tr("UI_MISSION_DIFFICULTY") % tr(difficulty_key),
		tr("UI_MISSION_REWARD") % reward,
	]

func _apply_selected_mission_style() -> void:
	mission_one_button.modulate = Color(1, 1, 1, 1)
	mission_two_button.modulate = Color(1, 1, 1, 1)
	mission_three_button.modulate = Color(1, 1, 1, 1)
	match selected_mission_id:
		"bastion":
			mission_one_button.modulate = Color(0.5, 1.0, 0.7, 1.0)
		"gharok":
			mission_two_button.modulate = Color(0.5, 1.0, 0.7, 1.0)
		"temple":
			mission_three_button.modulate = Color(0.5, 1.0, 0.7, 1.0)

func _select_mission(mission_id: String, mission_key: String) -> void:
	var mission_name = tr(mission_key)
	selected_mission_id = mission_id
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.selected_mission_id = mission_id
		game_state.selected_mission_name = mission_name
	_apply_selected_mission_style()
	print("Campaña seleccionada: %s" % mission_name)
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")

func _on_mission_one_pressed() -> void:
	_select_mission("bastion", "UI_MISSION_BASTION")

func _on_mission_two_pressed() -> void:
	_select_mission("gharok", "UI_MISSION_GHAROK")

func _on_mission_three_pressed() -> void:
	_select_mission("temple", "UI_MISSION_TEMPLE")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
