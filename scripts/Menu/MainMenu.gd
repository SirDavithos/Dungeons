extends Control

@onready var start_button: Button = %StartButton
@onready var multiplayer_button: Button = %MultiplayerButton
@onready var settings_button: Button = %SettingsButton
@onready var extras_button: Button = %ExtrasButton
@onready var quit_button: Button = %QuitButton
@onready var title_label: Label = $Content/Center/Panel/Margin/VBox/Title
@onready var subtitle_label: Label = $Content/Center/Panel/Margin/VBox/Subtitle

func _ready() -> void:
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
	var game_state = get_node_or_null("/root/GameState")
	var selected_language = "Español"
	if game_state != null and game_state.language in ["Español", "English"]:
		selected_language = game_state.language

	if selected_language == "English":
		title_label.text = "DUNGEONS"
		subtitle_label.text = "The Last Bastion"
		start_button.text = "Play solo"
		multiplayer_button.text = "Multiplayer"
		settings_button.text = "Settings"
		extras_button.text = "Extras"
		quit_button.text = "Quit"
	else:
		title_label.text = "DUNGEONS"
		subtitle_label.text = "The Last Bastion"
		start_button.text = "Jugar solo"
		multiplayer_button.text = "Multijugador"
		settings_button.text = "Configuración"
		extras_button.text = "Extras"
		quit_button.text = "Salir"

func _on_start_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.current_mode = "solo"
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")

func _on_multiplayer_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")

func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Settings/Settings.tscn")

func _on_extras_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Menu/Extras.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
