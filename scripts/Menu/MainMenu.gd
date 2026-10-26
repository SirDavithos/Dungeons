extends Control

const GraphicsSettingsScript = preload("res://scripts/Menu/GraphicsSettings.gd")

@onready var start_button: Button = %StartButton
@onready var multiplayer_button: Button = %MultiplayerButton
@onready var settings_button: Button = %SettingsButton
@onready var extras_button: Button = %ExtrasButton
@onready var quit_button: Button = %QuitButton
@onready var title_label: Label = $Content/Center/Panel/Margin/VBox/Title
@onready var subtitle_label: Label = $Content/Center/Panel/Margin/VBox/Subtitle

func _ready() -> void:
	GraphicsSettingsScript.apply_saved_settings()
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_music"):
		audio_manager.play_music("res://extras/music/th06_01.wav")
		
	start_button.pressed.connect(_on_start_pressed)
	multiplayer_button.pressed.connect(_on_multiplayer_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	extras_button.pressed.connect(_on_extras_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	_apply_language_labels()
	start_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_quit_pressed()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_GAME_TITLE")
	subtitle_label.text = tr("UI_GAME_SUBTITLE")
	start_button.text = tr("UI_PLAY_SOLO")
	multiplayer_button.text = tr("UI_MULTIPLAYER")
	settings_button.text = tr("UI_SETTINGS")
	extras_button.text = tr("UI_EXTRAS")
	quit_button.text = tr("UI_QUIT")

func _on_start_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.current_mode = "solo"
	var room_manager = get_node_or_null("/root/RoomManager")
	if room_manager != null and not str(room_manager.active_room_id).is_empty():
		room_manager.leave_room()
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")

func _on_multiplayer_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")

func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Settings/Settings.tscn")

func _on_extras_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Menu/Extras.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
