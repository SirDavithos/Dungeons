extends Control

@onready var graphics_button: Button = %GraphicsButton
@onready var audio_button: Button = %AudioButton
@onready var controls_button: Button = %ControlsButton
@onready var language_button: OptionButton = %LanguageButton
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title
@onready var language_label: Label = $Margin/VBox/LanguageLabel

func _ready() -> void:
	graphics_button.pressed.connect(_on_graphics_pressed)
	audio_button.pressed.connect(_on_audio_pressed)
	controls_button.pressed.connect(_on_controls_pressed)
	language_button.clear()
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	var language_names: Array[String] = ["Español", "English"]
	if localization_manager != null:
		language_names = localization_manager.get_language_names()
	for language_name in language_names:
		language_button.add_item(language_name)

	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		var language_index = language_names.find(game_state.language)
		if language_index != -1:
			language_button.select(language_index)
		else:
			language_button.select(0)
	else:
		language_button.select(0)

	language_button.item_selected.connect(_on_language_selected)
	back_button.pressed.connect(_on_back_pressed)
	_apply_language_labels()
	
	# Navegación por teclado
	graphics_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_SETTINGS_TITLE")
	graphics_button.text = tr("UI_GRAPHICS")
	audio_button.text = tr("UI_AUDIO")
	controls_button.text = tr("UI_CONTROLS")
	language_label.text = tr("UI_LANGUAGE")
	back_button.text = tr("UI_BACK")

func _on_graphics_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Settings/GraphicsSettings.tscn")

func _on_audio_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Settings/AudioSettings.tscn")

func _on_controls_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Settings/ControlsSettings.tscn")

func _on_language_selected(index: int) -> void:
	var selected_language = language_button.get_item_text(index)
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.language = selected_language
	_apply_language_labels()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Menu/MainMenu.tscn")
