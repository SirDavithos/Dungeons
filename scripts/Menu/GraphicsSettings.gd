extends Control

@onready var quality_button: OptionButton = %QualityButton
@onready var resolution_button: OptionButton = %ResolutionButton
@onready var window_mode_button: OptionButton = %WindowModeButton
@onready var apply_button: Button = %ApplyButton
@onready var back_button: Button = %BackButton

func _ready() -> void:
	quality_button.clear()
	quality_button.add_item("Bajo")
	quality_button.add_item("Medio")
	quality_button.add_item("Alto")

	resolution_button.clear()
	resolution_button.add_item("1280x720")
	resolution_button.add_item("1366x768")
	resolution_button.add_item("1600x900")
	resolution_button.add_item("1920x1080")
	resolution_button.add_item("2560x1440")

	window_mode_button.clear()
	window_mode_button.add_item("Ventana")
	window_mode_button.add_item("Pantalla completa")
	window_mode_button.add_item("Sin bordes")

	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		var quality_index = ["Bajo", "Medio", "Alto"].find(game_state.graphics_quality)
		if quality_index != -1:
			quality_button.select(quality_index)
		else:
			quality_button.select(1)

		var resolution_index = ["1280x720", "1366x768", "1600x900", "1920x1080", "2560x1440"].find(game_state.window_resolution)
		if resolution_index != -1:
			resolution_button.select(resolution_index)
		else:
			resolution_button.select(3)

		var mode_index = ["Ventana", "Pantalla completa", "Sin bordes"].find(game_state.window_mode)
		if mode_index != -1:
			window_mode_button.select(mode_index)
		else:
			window_mode_button.select(0)

	apply_button.pressed.connect(_on_apply_pressed)
	back_button.pressed.connect(_on_back_pressed)
	quality_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_apply_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		return

	var selected_quality = quality_button.get_item_text(quality_button.selected)
	game_state.graphics_quality = selected_quality

	var selected_resolution = resolution_button.get_item_text(resolution_button.selected)
	game_state.window_resolution = selected_resolution
	_apply_resolution(selected_resolution)

	var selected_mode = window_mode_button.get_item_text(window_mode_button.selected)
	game_state.window_mode = selected_mode
	_apply_window_mode(selected_mode)
	_apply_quality(selected_quality)

	print("Configuración gráfica aplicada: %s | %s | %s" % [selected_quality, selected_resolution, selected_mode])

func _apply_quality(selected_quality: String) -> void:
	var viewport = get_viewport()
	if viewport != null:
		match selected_quality:
			"Bajo":
				RenderingServer.viewport_set_use_debanding(viewport, false)
				Engine.max_fps = 60
			"Medio":
				RenderingServer.viewport_set_use_debanding(viewport, false)
				Engine.max_fps = 75
			"Alto":
				RenderingServer.viewport_set_use_debanding(viewport, true)
				Engine.max_fps = 120
			_:
				RenderingServer.viewport_set_use_debanding(viewport, false)
				Engine.max_fps = 60
	else:
		match selected_quality:
			"Bajo":
				Engine.max_fps = 60
			"Medio":
				Engine.max_fps = 75
			"Alto":
				Engine.max_fps = 120
			_:
				Engine.max_fps = 60

func _apply_resolution(resolution_text: String) -> void:
	var parts = resolution_text.split("x")
	if parts.size() != 2:
		return
	var width = int(parts[0])
	var height = int(parts[1])
	DisplayServer.window_set_size(Vector2i(width, height))

func _apply_window_mode(mode_name: String) -> void:
	match mode_name:
		"Ventana":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		"Pantalla completa":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"Sin bordes":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		_:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Settings/Settings.tscn")
