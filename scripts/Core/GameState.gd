extends Node

const ExtrasCatalogScript = preload("res://scripts/Systems/Extras/ExtrasCatalog.gd")
const DifficultyCatalogSystem = preload("res://scripts/Campaign/DifficultyCatalog.gd")

signal extra_unlocked(category: String, extra_id: String)

const GAME_DATA_PATH: String = "user://game_progress.cfg"
const EXTRAS_UNLOCKS_PATH: String = "user://extras_unlocked.cfg"
const DEFAULT_INPUT_BINDINGS: Dictionary = {
	"move_left": {"type": "key", "code": KEY_A},
	"move_right": {"type": "key", "code": KEY_D},
	"move_forward": {"type": "key", "code": KEY_W},
	"move_back": {"type": "key", "code": KEY_S},
	"jump": {"type": "key", "code": KEY_SPACE},
	"interact": {"type": "key", "code": KEY_E},
	"swap_weapon": {"type": "key", "code": KEY_Q},
	"toggle_microphone": {"type": "key", "code": KEY_C},
	"open_inventory": {"type": "key", "code": KEY_I},
	"open_skills": {"type": "key", "code": KEY_H},
	"quick_slot_1": {"type": "key", "code": KEY_1},
	"quick_slot_2": {"type": "key", "code": KEY_2},
	"quick_slot_3": {"type": "key", "code": KEY_3},
	"quick_slot_4": {"type": "key", "code": KEY_4},
	"ping_quick": {"type": "key", "code": KEY_Z},
	"skill_1": {"type": "key", "code": KEY_R},
	"skill_2": {"type": "key", "code": KEY_F},
	"skill_3": {"type": "key", "code": KEY_V},
	"skill_4": {"type": "key", "code": KEY_X},
	"open_chat": {"type": "key", "code": KEY_U},
	"attack_primary": {"type": "mouse", "code": MOUSE_BUTTON_LEFT},
	"defend_parry": {"type": "mouse", "code": MOUSE_BUTTON_RIGHT},
}

var current_mode: String = "solo"
var selected_character_name: String = "Personaje"
var selected_character_slot: int = -1
var lobby_bot_slots: Array = []
var active_campaign_id: StringName = &""
var campaign_mission_index: int = -1
var selected_campaign_id: StringName = &""
var selected_difficulty_id: String = "normal"
var selected_mission_id: String = ""
var selected_mission_name: String = ""

var graphics_quality: String = "Media"
var window_resolution: String = "1280x720"
var window_mode: String = "Ventana"
var fullscreen_enabled: bool = false
var language: String:
	get:
		var localization_manager = get_node_or_null("/root/LocalizationManager")
		if localization_manager != null:
			return localization_manager.get_language_name()
		return "Español"
	set(value):
		var localization_manager = get_node_or_null("/root/LocalizationManager")
		if localization_manager != null:
			localization_manager.set_language_name(value)
var master_volume: float = 80.0
var music_volume: float = 70.0
var sfx_volume: float = 85.0
var microphone_volume: float = 70.0
var microphone_enabled: bool = true
var microphone_sensitivity: float = 70.0
var microphone_device: String = ""
var extras_unlocked: Dictionary = {
	"music": ["menu_theme"],
	"lore": ["intro"],
	"gallery": ["cover_art"],
}
var extras_catalog = ExtrasCatalogScript.new()
var extras_catalog_loaded: bool = false
var input_bindings: Dictionary = {}

func _ready() -> void:
	if input_bindings.is_empty():
		reset_input_bindings()
	else:
		apply_input_bindings()
	extras_catalog_loaded = extras_catalog.load_catalog()
	_load_game_progress()
	_load_extra_unlocks()

func _clone_binding(binding: Dictionary) -> Dictionary:
	if binding.is_empty():
		return {"type": "key", "code": KEY_UNKNOWN}
	return {
		"type": binding.get("type", "key"),
		"code": int(binding.get("code", KEY_UNKNOWN)),
	}

func reset_input_bindings() -> void:
	input_bindings.clear()
	for action_name in DEFAULT_INPUT_BINDINGS.keys():
		input_bindings[action_name] = _clone_binding(DEFAULT_INPUT_BINDINGS[action_name])
	apply_input_bindings()

func _create_input_event(binding: Dictionary) -> InputEvent:
	if binding.get("type") == "mouse":
		var mouse_event = InputEventMouseButton.new()
		mouse_event.button_index = int(binding.get("code", MOUSE_BUTTON_LEFT))
		mouse_event.pressed = true
		return mouse_event
	var key_event = InputEventKey.new()
	key_event.physical_keycode = int(binding.get("code", KEY_UNKNOWN))
	key_event.keycode = int(binding.get("code", KEY_UNKNOWN))
	return key_event

func apply_input_bindings() -> void:
	for action_name in DEFAULT_INPUT_BINDINGS.keys():
		var binding = _clone_binding(input_bindings.get(action_name, DEFAULT_INPUT_BINDINGS[action_name]))
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		InputMap.action_erase_events(action_name)
		var event: InputEvent = _create_input_event(binding)
		if event != null:
			InputMap.action_add_event(action_name, event)
		input_bindings[action_name] = binding

func set_input_binding(action_name: String, binding: Dictionary) -> void:
	if action_name == "":
		return
	input_bindings[action_name] = _clone_binding(binding)
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	InputMap.action_erase_events(action_name)
	var event: InputEvent = _create_input_event(input_bindings[action_name])
	if event != null:
		InputMap.action_add_event(action_name, event)

func set_input_binding_from_event(action_name: String, event: InputEvent) -> void:
	if event is InputEventKey:
		set_input_binding(action_name, {"type": "key", "code": int(event.keycode)})
	elif event is InputEventMouseButton:
		set_input_binding(action_name, {"type": "mouse", "code": int(event.button_index)})

func get_input_binding(action_name: String) -> Dictionary:
	if input_bindings.has(action_name):
		return _clone_binding(input_bindings[action_name])
	return _clone_binding(DEFAULT_INPUT_BINDINGS.get(action_name, {"type": "key", "code": KEY_UNKNOWN}))

func get_input_binding_name(action_name: String) -> String:
	var binding = get_input_binding(action_name)
	if binding.get("type") == "mouse":
		var button_index = int(binding.get("code", MOUSE_BUTTON_LEFT))
		if button_index == MOUSE_BUTTON_LEFT:
			return "Left Click" if language == "English" else "Click izquierdo"
		if button_index == MOUSE_BUTTON_RIGHT:
			return "Right Click" if language == "English" else "Click derecho"
		return "Mouse" if language == "English" else "Ratón"
	var keycode = int(binding.get("code", KEY_UNKNOWN))
	if keycode == KEY_UNKNOWN or keycode == 0:
		return "Unassigned" if language == "English" else "Sin asignar"
	return OS.get_keycode_string(keycode)

func unlock_extra(category: String, extra_id: String) -> bool:
	if not extras_unlocked.has(category):
		push_error("Cannot unlock Extra in unknown category '%s'." % category)
		return false
	if extra_id.is_empty():
		push_error("Cannot unlock an Extra with an empty ID.")
		return false
	if not extras_catalog_loaded:
		push_error("Cannot unlock Extra '%s': catalog is unavailable." % extra_id)
		return false
	if extras_catalog.get_entry(category, extra_id).is_empty():
		push_error("Cannot unlock unknown Extra '%s/%s'." % [category, extra_id])
		return false
	if extras_unlocked[category].has(extra_id):
		return false

	var updated_unlocks: Dictionary = extras_unlocked.duplicate(true)
	updated_unlocks[category].append(extra_id)
	var save_error := _save_extra_unlocks(updated_unlocks)
	if save_error != OK:
		push_error("Could not persist Extra unlock '%s/%s': %s" % [
			category,
			extra_id,
			error_string(save_error),
		])
		return false

	extras_unlocked = updated_unlocks
	extra_unlocked.emit(category, extra_id)
	return true

func is_extra_unlocked(category: String, extra_id: String) -> bool:
	if not extras_unlocked.has(category):
		return false
	return extras_unlocked[category].has(extra_id)

func save_game_progress() -> void:
	var save_data := ConfigFile.new()
	if FileAccess.file_exists(GAME_DATA_PATH):
		var load_error := save_data.load(GAME_DATA_PATH)
		if load_error != OK:
			push_error("Could not update game progress '%s': %s" % [
				GAME_DATA_PATH,
				error_string(load_error),
			])
			return
	save_data.set_value("campaign", "active_campaign_id", String(active_campaign_id))
	save_data.set_value("campaign", "mission_index", campaign_mission_index)
	save_data.set_value("campaign", "selected_campaign_id", String(selected_campaign_id))
	save_data.set_value("campaign", "selected_mission_id", selected_mission_id)
	save_data.set_value("campaign", "selected_mission_name", selected_mission_name)
	save_data.set_value("campaign", "selected_difficulty_id", selected_difficulty_id)
	save_data.set_value("campaign", "selected_character_slot", selected_character_slot)
	save_data.set_value("campaign", "selected_character_name", selected_character_name)
	var save_error := save_data.save(GAME_DATA_PATH)
	if save_error != OK:
		push_error("Could not save game progress to '%s': %s" % [GAME_DATA_PATH, error_string(save_error)])

func _load_game_progress() -> void:
	var save_data := ConfigFile.new()
	var load_error := save_data.load(GAME_DATA_PATH)
	if load_error == ERR_FILE_NOT_FOUND:
		return
	if load_error != OK:
		push_error("Could not load game progress from '%s': %s" % [
			GAME_DATA_PATH,
			error_string(load_error),
		])
		return
	selected_difficulty_id = DifficultyCatalogSystem.normalize_id(
		str(save_data.get_value("campaign", "selected_difficulty_id", "normal"))
	)
	active_campaign_id = StringName(save_data.get_value("campaign", "active_campaign_id", ""))
	campaign_mission_index = int(save_data.get_value("campaign", "mission_index", -1))
	selected_campaign_id = StringName(save_data.get_value("campaign", "selected_campaign_id", ""))
	selected_mission_id = str(save_data.get_value("campaign", "selected_mission_id", ""))
	selected_mission_name = str(save_data.get_value("campaign", "selected_mission_name", ""))
	selected_character_slot = int(save_data.get_value("campaign", "selected_character_slot", -1))
	selected_character_name = str(save_data.get_value("campaign", "selected_character_name", "Personaje"))

func restore_initial_game_data() -> void:
	active_campaign_id = &""
	campaign_mission_index = -1
	selected_campaign_id = &""
	selected_difficulty_id = "normal"
	selected_mission_id = ""
	selected_mission_name = ""
	selected_character_slot = 0
	selected_character_name = "Aelrin"
	save_game_progress()

	extras_unlocked = {
		"music": ["menu_theme"],
		"lore": ["intro"],
		"gallery": ["cover_art"],
	}
	var save_error := _save_extra_unlocks(extras_unlocked)
	if save_error != OK:
		push_error("Could not restore initial Extra unlocks: %s" % error_string(save_error))
		return
	extra_unlocked.emit("music", "")
	extra_unlocked.emit("lore", "")
	extra_unlocked.emit("gallery", "")

func _load_extra_unlocks() -> void:
	var settings := ConfigFile.new()
	var load_error := settings.load(EXTRAS_UNLOCKS_PATH)
	if load_error == ERR_FILE_NOT_FOUND:
		return
	if load_error != OK:
		push_error("Could not load Extra unlocks from '%s': %s" % [
			EXTRAS_UNLOCKS_PATH,
			error_string(load_error),
		])
		return

	for category in extras_unlocked:
		var stored_ids = settings.get_value("unlocked", category, [])
		if not stored_ids is Array:
			push_error("Stored Extra unlocks for category '%s' are not an Array." % category)
			continue
		for extra_id in stored_ids:
			if extra_id is String and not extras_unlocked[category].has(extra_id):
				extras_unlocked[category].append(extra_id)

func _save_extra_unlocks(unlocks: Dictionary) -> Error:
	var settings := ConfigFile.new()
	if FileAccess.file_exists(EXTRAS_UNLOCKS_PATH):
		var load_error := settings.load(EXTRAS_UNLOCKS_PATH)
		if load_error != OK:
			return load_error
	for category in unlocks:
		settings.set_value("unlocked", category, unlocks[category])
	return settings.save(EXTRAS_UNLOCKS_PATH)

func get_action_label(action_name: String) -> String:
	var labels: Dictionary = {
		"Español": {
				"move_left": "Movimiento izquierda",
			"move_right": "Movimiento derecha",
			"move_forward": "Movimiento adelante",
			"move_back": "Movimiento atrás",
			"jump": "Saltar",
			"interact": "Interactuar",
			"swap_weapon": "Cambiar arma",
			"toggle_microphone": "Micrófono",
			"open_inventory": "Inventario",
			"open_skills": "Habilidades",
			"quick_slot_1": "Slot rápido 1",
			"quick_slot_2": "Slot rápido 2",
			"quick_slot_3": "Slot rápido 3",
			"quick_slot_4": "Slot rápido 4",
			"ping_quick": "Ping rápido",
			"skill_1": "Primera habilidad",
			"skill_2": "Segunda habilidad",
			"skill_3": "Tercera habilidad",
			"skill_4": "Cuarta habilidad",
			"open_chat": "Chat de texto",
			"attack_primary": "Ataque principal",
			"defend_parry": "Parry / defender",
		},
		"English": {
				"move_left": "Move left",
			"move_right": "Move right",
			"move_forward": "Move forward",
			"move_back": "Move back",
			"jump": "Jump",
			"interact": "Interact",
			"swap_weapon": "Swap weapon",
			"toggle_microphone": "Microphone",
			"open_inventory": "Inventory",
			"open_skills": "Skills",
			"quick_slot_1": "Quick slot 1",
			"quick_slot_2": "Quick slot 2",
			"quick_slot_3": "Quick slot 3",
			"quick_slot_4": "Quick slot 4",
			"ping_quick": "Quick ping",
			"skill_1": "First skill",
			"skill_2": "Second skill",
			"skill_3": "Third skill",
			"skill_4": "Fourth skill",
			"open_chat": "Text chat",
			"attack_primary": "Primary attack",
			"defend_parry": "Parry / defend",
		}
	}
	var selected_language: String = "Español"
	if language in labels:
		selected_language = language
	return labels[selected_language].get(action_name, action_name)
