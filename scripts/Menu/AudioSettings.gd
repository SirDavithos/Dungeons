extends Control

@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var microphone_slider: HSlider = %MicrophoneSlider
@onready var microphone_enabled_check: CheckBox = %MicrophoneEnabledCheckBox
@onready var microphone_sensitivity_slider: HSlider = %MicrophoneSensitivitySlider
@onready var microphone_device_button: OptionButton = %MicrophoneDeviceButton
@onready var microphone_test_button: Button = %MicrophoneTestButton
@onready var microphone_status_label: Label = %MicrophoneStatusLabel
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title
@onready var game_volume_label: Label = $Margin/VBox/GameVolumeLabel
@onready var master_label: Label = $Margin/VBox/MasterLabel
@onready var music_label: Label = $Margin/VBox/MusicLabel
@onready var sfx_label: Label = $Margin/VBox/SfxLabel
@onready var microphone_section_label: Label = $Margin/VBox/MicrophoneSectionLabel
@onready var microphone_label: Label = $Margin/VBox/MicrophoneLabel
@onready var microphone_device_label: Label = $Margin/VBox/MicrophoneDeviceLabel
@onready var microphone_sensitivity_label: Label = $Margin/VBox/MicrophoneSensitivityLabel

const MICROPHONE_DEVICES: Array[String] = [
	"Predeterminado",
	"Micrófono del sistema",
	"Entrada de audio USB",
	"Entrada de voz 2",
]
const MICROPHONE_DEVICE_KEYS: Array[String] = [
	"UI_MIC_DEVICE_DEFAULT",
	"UI_MIC_DEVICE_SYSTEM",
	"UI_MIC_DEVICE_USB",
	"UI_MIC_DEVICE_VOICE_2",
]

var microphone_status_key: String = "UI_MIC_STATUS_READY"
var microphone_status_value: int = 0

func _ready() -> void:
	_ensure_audio_buses()
	_populate_microphone_devices()
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		master_slider.value = game_state.master_volume
		music_slider.value = game_state.music_volume
		sfx_slider.value = game_state.sfx_volume
		microphone_slider.value = game_state.microphone_volume
		microphone_enabled_check.button_pressed = game_state.microphone_enabled
		microphone_sensitivity_slider.value = game_state.microphone_sensitivity
	else:
		master_slider.value = 80
		music_slider.value = 70
		sfx_slider.value = 85
		microphone_slider.value = 70
		microphone_enabled_check.button_pressed = true
		microphone_sensitivity_slider.value = 70

	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	microphone_slider.value_changed.connect(_on_microphone_changed)
	microphone_enabled_check.toggled.connect(_on_microphone_enabled_toggled)
	microphone_sensitivity_slider.value_changed.connect(_on_microphone_sensitivity_changed)
	microphone_device_button.item_selected.connect(_on_microphone_device_selected)
	microphone_test_button.pressed.connect(_on_test_microphone_pressed)
	back_button.pressed.connect(_on_back_pressed)
	_apply_microphone_state()
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	master_slider.grab_focus()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	_populate_microphone_devices()
	_refresh_microphone_status()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_AUDIO_SETTINGS_TITLE")
	game_volume_label.text = tr("UI_GAME_VOLUME")
	master_label.text = tr("UI_MASTER_VOLUME")
	music_label.text = tr("UI_MUSIC_VOLUME")
	sfx_label.text = tr("UI_SFX_VOLUME")
	microphone_section_label.text = tr("UI_MICROPHONE")
	microphone_label.text = tr("UI_MICROPHONE_VOLUME")
	microphone_enabled_check.text = tr("UI_MICROPHONE_ENABLED")
	microphone_device_label.text = tr("UI_MICROPHONE_DEVICE")
	microphone_sensitivity_label.text = tr("UI_MICROPHONE_SENSITIVITY")
	microphone_test_button.text = tr("UI_MICROPHONE_TEST")
	back_button.text = tr("UI_BACK")
	for index in MICROPHONE_DEVICE_KEYS.size():
		microphone_device_button.set_item_text(index, tr(MICROPHONE_DEVICE_KEYS[index]))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _ensure_audio_buses() -> void:
	var required_buses = ["Master", "Music", "SFX", "Microphone"]
	for bus_name in required_buses:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, bus_name)
			if bus_name == "Master":
				AudioServer.set_bus_volume_db(AudioServer.get_bus_count() - 1, 0.0)
			if bus_name == "Music":
				AudioServer.set_bus_volume_db(AudioServer.get_bus_count() - 1, -3.0)
			if bus_name == "SFX":
				AudioServer.set_bus_volume_db(AudioServer.get_bus_count() - 1, 0.0)
			if bus_name == "Microphone":
				AudioServer.set_bus_volume_db(AudioServer.get_bus_count() - 1, -6.0)

func _populate_microphone_devices() -> void:
	var selected_device = "Predeterminado"
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and game_state.microphone_device != "":
		selected_device = game_state.microphone_device
	var selected_index = MICROPHONE_DEVICES.find(selected_device)
	if selected_index == -1:
		selected_index = 0

	microphone_device_button.clear()
	for key in MICROPHONE_DEVICE_KEYS:
		microphone_device_button.add_item(tr(key))
	microphone_device_button.select(selected_index)
	if game_state != null:
		game_state.microphone_device = MICROPHONE_DEVICES[selected_index]
	if microphone_status_key == "UI_MIC_STATUS_READY":
		microphone_status_value = selected_index
		_refresh_microphone_status()

func _on_master_changed(value: float) -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.master_volume = value
	_apply_bus_volume("Master", value)

func _on_music_changed(value: float) -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.music_volume = value
	_apply_bus_volume("Music", value)

func _on_sfx_changed(value: float) -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.sfx_volume = value
	_apply_bus_volume("SFX", value)

func _on_microphone_changed(value: float) -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.microphone_volume = value
	_apply_bus_volume("Microphone", value)
	_apply_microphone_state()

func _on_microphone_enabled_toggled(enabled: bool) -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.microphone_enabled = enabled
	_apply_microphone_state()

func _on_microphone_sensitivity_changed(value: float) -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.microphone_sensitivity = value
	microphone_status_key = "UI_MIC_STATUS_SENSITIVITY"
	microphone_status_value = int(value)
	_refresh_microphone_status()

func _on_microphone_device_selected(index: int) -> void:
	var selected_device = MICROPHONE_DEVICES[index]
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.microphone_device = selected_device
	microphone_status_key = "UI_MIC_STATUS_SELECTED"
	microphone_status_value = index
	_refresh_microphone_status()

func _on_test_microphone_pressed() -> void:
	var selected_index = microphone_device_button.selected
	var selected_device = MICROPHONE_DEVICES[selected_index]
	if selected_device == "" or selected_device == "No disponible":
		microphone_status_key = "UI_MIC_STATUS_UNAVAILABLE"
		_refresh_microphone_status()
		return

	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.microphone_device = selected_device
	microphone_status_key = "UI_MIC_STATUS_TESTED"
	microphone_status_value = selected_index
	_refresh_microphone_status()

func _refresh_microphone_status() -> void:
	match microphone_status_key:
		"UI_MIC_STATUS_READY", "UI_MIC_STATUS_SELECTED", "UI_MIC_STATUS_TESTED":
			microphone_status_label.text = tr(microphone_status_key) % tr(MICROPHONE_DEVICE_KEYS[microphone_status_value])
		"UI_MIC_STATUS_SENSITIVITY":
			microphone_status_label.text = tr(microphone_status_key) % microphone_status_value
		_:
			microphone_status_label.text = tr(microphone_status_key)

func _apply_microphone_state() -> void:
	var bus_index = AudioServer.get_bus_index("Microphone")
	if bus_index == -1:
		return
	var enabled = microphone_enabled_check.button_pressed
	AudioServer.set_bus_mute(bus_index, not enabled)
	if enabled:
		_apply_bus_volume("Microphone", microphone_slider.value)
	else:
		AudioServer.set_bus_volume_db(bus_index, -80.0)

func _apply_bus_volume(bus_name: String, value: float) -> void:
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return
	var normalized = clamp(value / 100.0, 0.0, 1.0)
	var volume_db = linear_to_db(normalized)
	AudioServer.set_bus_volume_db(bus_index, volume_db)
	AudioServer.set_bus_mute(bus_index, normalized <= 0.0)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Settings/Settings.tscn")
