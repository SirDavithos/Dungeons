extends Control

@onready var easy_button: Button = %EasyButton
@onready var normal_button: Button = %NormalButton
@onready var hard_button: Button = %HardButton
@onready var continue_button: Button = %ContinueButton
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title

const SELECTABLE_DIFFICULTIES: Array[String] = ["easy", "normal", "hard"]

func _ready() -> void:
	easy_button.pressed.connect(_on_easy_pressed)
	normal_button.pressed.connect(_on_normal_pressed)
	hard_button.pressed.connect(_on_hard_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("Cannot initialize difficulty selection: GameState autoload is unavailable.")
		return
	if not SELECTABLE_DIFFICULTIES.has(game_state.selected_difficulty_id):
		game_state.selected_difficulty_id = "normal"
	_update_selection_style()
	_focus_selected_difficulty()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_DIFFICULTY_TITLE")
	easy_button.text = tr("UI_DIFFICULTY_EASY")
	normal_button.text = tr("UI_DIFFICULTY_NORMAL")
	hard_button.text = tr("UI_DIFFICULTY_HARD")
	continue_button.text = tr("UI_CONTINUE")
	back_button.text = tr("UI_BACK")

func _on_easy_pressed() -> void:
	_select_difficulty("easy")

func _on_normal_pressed() -> void:
	_select_difficulty("normal")

func _on_hard_pressed() -> void:
	_select_difficulty("hard")

func _select_difficulty(difficulty_id: String) -> void:
	if not SELECTABLE_DIFFICULTIES.has(difficulty_id):
		push_error("Unknown selectable difficulty '%s'." % difficulty_id)
		return
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("Cannot select difficulty: GameState autoload is unavailable.")
		return
	game_state.selected_difficulty_id = difficulty_id
	game_state.save_game_progress()
	_update_selection_style()

func _update_selection_style() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		return
	easy_button.modulate = Color.WHITE
	normal_button.modulate = Color.WHITE
	hard_button.modulate = Color.WHITE
	match game_state.selected_difficulty_id:
		"easy":
			easy_button.modulate = Color(0.5, 1.0, 0.7, 1.0)
		"normal":
			normal_button.modulate = Color(0.5, 1.0, 0.7, 1.0)
		"hard":
			hard_button.modulate = Color(0.5, 1.0, 0.7, 1.0)

func _focus_selected_difficulty() -> void:
	var game_state = get_node_or_null("/root/GameState")
	var selected_id: String = "normal"
	if game_state != null:
		selected_id = str(game_state.selected_difficulty_id)
	match selected_id:
		"easy":
			easy_button.grab_focus()
		"hard":
			hard_button.grab_focus()
		_:
			normal_button.grab_focus()

func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/LevelSelection.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/CampaignMode.tscn")
