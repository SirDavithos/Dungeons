extends Control

@onready var quality_button: OptionButton = %QualityButton
@onready var resolution_button: OptionButton = %ResolutionButton
@onready var window_mode_button: OptionButton = %WindowModeButton
@onready var apply_button: Button = %ApplyButton
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title
@onready var quality_label: Label = $Margin/VBox/QualityLabel
@onready var resolution_label: Label = $Margin/VBox/ResolutionLabel
@onready var window_mode_label: Label = $Margin/VBox/WindowModeLabel

const QUALITY_VALUES: Array[String] = ["Bajo", "Medio", "Alto"]
const QUALITY_KEYS: Array[String] = ["UI_QUALITY_LOW", "UI_QUALITY_MEDIUM", "UI_QUALITY_HIGH"]
const RESOLUTION_VALUES: Array[String] = ["1280x720", "1366x768", "1600x900", "1920x1080", "2560x1440"]
const WINDOW_MODE_VALUES: Array[String] = ["Ventana", "Pantalla completa", "Sin bordes"]
const WINDOW_MODE_KEYS: Array[String] = ["UI_WINDOWED", "UI_FULLSCREEN", "UI_BORDERLESS"]

func _ready() -> void:
	quality_button.clear()
	for key in QUALITY_KEYS:
		quality_button.add_item(tr(key))

	resolution_button.clear()
	for resolution in RESOLUTION_VALUES:
		resolution_button.add_item(resolution)

	window_mode_button.clear()
	for key in WINDOW_MODE_KEYS:
		window_mode_button.add_item(tr(key))

	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		var quality_index = QUALITY_VALUES.find(game_state.graphics_quality)
		if quality_index != -1:
			quality_button.select(quality_index)
		else:
			quality_button.select(1)

		var resolution_index = RESOLUTION_VALUES.find(game_state.window_resolution)
		if resolution_index != -1:
			resolution_button.select(resolution_index)
		else:
			resolution_button.select(3)

		var mode_index = WINDOW_MODE_VALUES.find(game_state.window_mode)
		if mode_index != -1:
			window_mode_button.select(mode_index)
		else:
			window_mode_button.select(0)

	apply_button.pressed.connect(_on_apply_pressed)
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	quality_button.grab_focus()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_GRAPHICS_SETTINGS_TITLE")
	quality_label.text = tr("UI_GRAPHICS_QUALITY")
	resolution_label.text = tr("UI_RESOLUTION")
	window_mode_label.text = tr("UI_WINDOW_MODE")
	apply_button.text = tr("UI_APPLY")
	back_button.text = tr("UI_BACK")
	for index in QUALITY_KEYS.size():
		quality_button.set_item_text(index, tr(QUALITY_KEYS[index]))
	for index in WINDOW_MODE_KEYS.size():
		window_mode_button.set_item_text(index, tr(WINDOW_MODE_KEYS[index]))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_apply_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		return

	var selected_quality = QUALITY_VALUES[quality_button.selected]
	game_state.graphics_quality = selected_quality

	var selected_resolution = RESOLUTION_VALUES[resolution_button.selected]
	game_state.window_resolution = selected_resolution

	var selected_mode = WINDOW_MODE_VALUES[window_mode_button.selected]
	game_state.window_mode = selected_mode
	apply_settings(selected_quality, selected_resolution, selected_mode)
	game_state.save_settings()

	print("Configuración gráfica aplicada: %s | %s | %s" % [selected_quality, selected_resolution, selected_mode])

## Aplica una combinación completa. El orden importa: cambiar el tamaño mientras
## la ventana sigue en pantalla completa deja el viewport con un tamaño que no
## coincide con la ventana al volver al modo ventana.
static func apply_settings(quality: String, resolution: String, mode: String) -> void:
	apply_window_mode(mode)
	if mode != "Pantalla completa":
		apply_resolution(resolution)
	apply_quality(quality)

## Reaplica los ajustes guardados al arrancar el juego.
static func apply_saved_settings() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var game_state = tree.root.get_node_or_null("GameState") if tree != null and tree.root != null else null
	if game_state == null:
		return
	apply_settings(
		str(game_state.graphics_quality),
		str(game_state.window_resolution),
		str(game_state.window_mode)
	)

static func apply_quality(selected_quality: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var root_viewport: Viewport = tree.root if tree != null else null
	match selected_quality:
		"Bajo":
			_set_debanding(root_viewport, false)
			Engine.max_fps = 60
		"Medio":
			_set_debanding(root_viewport, false)
			Engine.max_fps = 75
		"Alto":
			_set_debanding(root_viewport, true)
			Engine.max_fps = 120
		_:
			_set_debanding(root_viewport, false)
			Engine.max_fps = 60

static func _set_debanding(viewport: Viewport, enabled: bool) -> void:
	if viewport == null:
		return
	RenderingServer.viewport_set_use_debanding(viewport.get_viewport_rid(), enabled)

static func apply_resolution(resolution_text: String) -> void:
	var parts = resolution_text.split("x")
	if parts.size() != 2:
		return
	var width = int(parts[0])
	var height = int(parts[1])
	var screen = DisplayServer.window_get_current_screen()
	var usable = DisplayServer.screen_get_usable_rect(screen)
	# La resolución pedida puede ser mayor que el área útil de la pantalla (por
	# ejemplo 1920x1080 en un monitor 1080p con barra de tareas). Si se aplica
	# tal cual, el borde inferior de la ventana queda fuera de la pantalla y
	# recorta el HUD. Se limita al área útil menos un margen para la barra de
	# título de la ventana y se centra.
	var window_margin = 60
	var max_size = Vector2i(usable.size.x, maxi(320, usable.size.y - window_margin))
	var window_size = Vector2i(mini(width, max_size.x), mini(height, max_size.y))
	DisplayServer.window_set_size(window_size)
	var centered = usable.position + (usable.size - window_size) / 2
	DisplayServer.window_set_position(Vector2i(maxi(centered.x, usable.position.x), maxi(centered.y, usable.position.y)))

static func apply_window_mode(mode_name: String) -> void:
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
