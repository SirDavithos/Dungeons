extends Node

const MAX_SLOTS: int = 4
const SAVE_PATH: String = "user://characters.cfg"
const SAVE_CHECK_INTERVAL: float = 1.0

var pending_slot: int = -1
var characters: Array = []
var _save_check_timer: float = 0.0
var _saved_snapshot: Array = []
var _suspend_saves: bool = false
var _save_enabled: bool = true

func _ready() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		if not _load_characters():
			push_error("Character data could not be loaded; using initial data without replacing the save.")
			_save_enabled = false
			characters = [null, null, null, null]
			_suspend_saves = true
			_seed_default_characters()
			_suspend_saves = false
	else:
		characters = [null, null, null, null]
		_suspend_saves = true
		_seed_default_characters()
		_suspend_saves = false
		save_now()
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		var selected_slot = int(game_state.selected_character_slot)
		if selected_slot >= 0 and get_character(selected_slot) == null:
			game_state.selected_character_slot = -1
			game_state.selected_character_name = "Personaje"
			game_state.save_game_progress()
	_saved_snapshot = characters.duplicate(true)

func _process(delta: float) -> void:
	_save_check_timer += delta
	if _save_check_timer < SAVE_CHECK_INTERVAL:
		return
	_save_check_timer = 0.0
	if characters != _saved_snapshot:
		save_now()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if not characters.is_empty():
			save_now()

func _load_characters() -> bool:
	var save_data := ConfigFile.new()
	var load_error := save_data.load(SAVE_PATH)
	if load_error != OK:
		push_error("Could not load character data from '%s': %s" % [SAVE_PATH, error_string(load_error)])
		return false
	var stored_characters = save_data.get_value("characters", "slots", null)
	if not stored_characters is Array or stored_characters.size() != MAX_SLOTS:
		push_error("Character save must contain exactly %d slots." % MAX_SLOTS)
		return false
	for character in stored_characters:
		if character != null and not character is Dictionary:
			push_error("Character save contains a slot that is not a Dictionary.")
			return false
	characters = stored_characters.duplicate(true)
	return true

func save_now() -> void:
	if not _save_enabled:
		return
	var save_data := ConfigFile.new()
	if FileAccess.file_exists(SAVE_PATH):
		var load_error := save_data.load(SAVE_PATH)
		if load_error != OK:
			push_error("Could not update character save '%s': %s" % [SAVE_PATH, error_string(load_error)])
			return
	save_data.set_value("characters", "slots", characters)
	var save_error := save_data.save(SAVE_PATH)
	if save_error != OK:
		push_error("Could not save character data to '%s': %s" % [SAVE_PATH, error_string(save_error)])
		return
	_saved_snapshot = characters.duplicate(true)

func restore_initial_data() -> void:
	_save_enabled = true
	characters = [null, null, null, null]
	_suspend_saves = true
	_seed_default_characters()
	_suspend_saves = false
	save_now()

func _seed_default_characters() -> void:
	var presets: Array = [
		{
			"name": "Aelrin",
			"sex": "hombre",
			"race": "elfo",
			"archetype": "mágico",
			"talent_tree_id": "elemental",
			"face": 1,
			"skin_tone": 1,
			"hairstyle": 1,
			"hair_color": 1,
			"level": 1,
			"max_health": 90,
			"max_mana": 100,
			"max_energy": 110,
			"health": 90,
			"mana": 100,
			"energy": 110,
			"resistance": 10,
			"power": 14,
			"agility": 18,
			"loadout": {"weapon_1_1": "staff", "weapon_2_1": "short_sword"},
			"color": Color(0.18, 0.85, 0.4),
			"scale": Vector3(1.25, 1.25, 1.25),
		},
		{
			"name": "Darian",
			"sex": "hombre",
			"race": "humano",
			"archetype": "físico",
			"talent_tree_id": "caballero",
			"face": 1,
			"skin_tone": 2,
			"hairstyle": 2,
			"hair_color": 2,
			"level": 1,
			"max_health": 100,
			"max_mana": 80,
			"max_energy": 100,
			"health": 100,
			"mana": 80,
			"energy": 100,
			"resistance": 10,
			"power": 10,
			"agility": 12,
			"loadout": {"weapon_1_1": "longbow", "weapon_2_1": "greatsword"},
			"color": Color(0.2, 0.5, 1.0),
			"scale": Vector3(1.0, 1.0, 1.0),
		},
		{
			"name": "Torgrim",
			"sex": "hombre",
			"race": "enano",
			"archetype": "físico",
			"talent_tree_id": "caballero",
			"face": 1,
			"skin_tone": 3,
			"hairstyle": 3,
			"hair_color": 3,
			"level": 1,
			"max_health": 110,
			"max_mana": 0,
			"max_energy": 80,
			"health": 110,
			"mana": 0,
			"energy": 80,
			"resistance": 18,
			"power": 14,
			"agility": 4,
			"loadout": {"weapon_1_1": "hatchet", "weapon_1_2": "shield_wood", "weapon_2_1": "hatchet"},
			"color": Color(0.45, 0.28, 0.14),
			"scale": Vector3(0.8, 0.8, 0.8),
		},
	]

	for index in range(presets.size()):
		if get_character(index) == null:
			add_character(index, presets[index])

func get_character(slot_index: int):
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return null
	if characters.size() <= slot_index:
		return null
	return characters[slot_index]

func add_character(slot_index: int, data: Dictionary) -> void:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return
	while characters.size() < MAX_SLOTS:
		characters.append(null)
	characters[slot_index] = data.duplicate(true)
	if not _suspend_saves:
		save_now()

func delete_character(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return
	if characters.size() <= slot_index:
		return
	characters[slot_index] = null
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and game_state.selected_character_slot == slot_index:
		game_state.selected_character_slot = -1
		game_state.selected_character_name = "Personaje"
		game_state.save_game_progress()
	save_now()

func get_first_empty_slot() -> int:
	for index in range(MAX_SLOTS):
		if get_character(index) == null:
			return index
	return -1
