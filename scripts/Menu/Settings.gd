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
	language_button.add_item("Español")
	language_button.add_item("English")

	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		var language_index = ["Español", "English"].find(game_state.language)
		if language_index != -1:
			language_button.select(language_index)
		else:
			language_button.select(0)
		game_state.language = language_button.get_item_text(language_button.selected)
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
	var game_state = get_node_or_null("/root/GameState")
	var selected_language = "Español"
	if game_state != null and game_state.language in ["Español", "English"]:
		selected_language = game_state.language

	if selected_language == "English":
		title_label.text = "Settings"
		graphics_button.text = "Graphics"
		audio_button.text = "Audio"
		controls_button.text = "Controls"
		language_label.text = "Language"
		back_button.text = "Back"
	else:
		title_label.text = "Configuración"
		graphics_button.text = "Gráficos"
		audio_button.text = "Sonido"
		controls_button.text = "Controles"
		language_label.text = "Idioma"
		back_button.text = "Atrás"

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
	print("Idioma seleccionado: %s" % selected_language)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Menu/MainMenu.tscn")
