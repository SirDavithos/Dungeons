extends Node

const MAX_SLOTS: int = 4
const SAVE_PATH: String = "user://characters.cfg"
const SAVE_CHECK_INTERVAL: float = 1.0
const PRESET_PATHS: Array[String] = [
	"res://resources/characters/presets/aelrin.tres",
	"res://resources/characters/presets/darian.tres",
	"res://resources/characters/presets/torgrim.tres",
]

var pending_slot: int = -1
var characters: Array = []
var _save_check_timer: float = 0.0
var _saved_snapshot: Array = []
var _suspend_saves: bool = false

func _ready() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		if not _load_characters():
			# El guardado inválido se conserva como .invalid y se reconstruye,
			# para no repetir el error en cada arranque.
			push_warning("Character save was invalid; rebuilding it from initial data.")
			_move_invalid_save_aside()
			characters = [null, null, null, null]
			_suspend_saves = true
			_seed_default_characters()
			_suspend_saves = false
			save_now()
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
	if save_data.load(SAVE_PATH) != OK:
		return false
	if not save_data.has_section_key("characters", "slots"):
		return false
	var stored_characters = save_data.get_value("characters", "slots", null)
	if not stored_characters is Array or stored_characters.size() != MAX_SLOTS:
		return false
	for character in stored_characters:
		if character != null and not character is Dictionary:
			return false
	characters = stored_characters.duplicate(true)
	for character in characters:
		if character is Dictionary:
			_normalize_character_data(character)
	return true

## Mueve el guardado inválido en vez de borrarlo: son datos descartables, pero
## conservarlo deja rastro para depurar la causa.
func _move_invalid_save_aside() -> void:
	var dir := DirAccess.open("user://")
	if dir == null:
		return
	dir.remove("characters.cfg.invalid")
	dir.rename("characters.cfg", "characters.cfg.invalid")

func save_now() -> void:
	var save_data := ConfigFile.new()
	save_data.set_value("characters", "slots", characters)
	var save_error := save_data.save(SAVE_PATH)
	if save_error != OK:
		push_error("Could not save character data to '%s': %s" % [SAVE_PATH, error_string(save_error)])
		return
	_saved_snapshot = characters.duplicate(true)

func restore_initial_data() -> void:
	characters = [null, null, null, null]
	_suspend_saves = true
	_seed_default_characters()
	_suspend_saves = false
	save_now()

func _seed_default_characters() -> void:
	var presets := _load_presets()
	for index in range(presets.size()):
		if get_character(index) == null:
			add_character(index, presets[index])

func _load_presets() -> Array[Dictionary]:
	var presets: Array[Dictionary] = []
	for path in PRESET_PATHS:
		if not ResourceLoader.exists(path):
			push_error("Character preset not found at '%s'." % path)
			continue
		var preset := ResourceLoader.load(path) as CharacterPreset
		if preset == null:
			push_error("Resource at '%s' is not a CharacterPreset." % path)
			continue
		for error in preset.validate():
			push_error("CharacterPreset '%s' (%s): %s." % [preset.id, path, error])
		presets.append(preset.to_character_dict())
	return presets

## Normaliza datos antiguos: ids del catálogo anterior, puntos de talento y
## perfiles sin kit. Un personaje nuevo guarda `starting_kit_path` vacío hasta
## que elige su talento raíz, que es el que entrega el equipo inicial.
func _normalize_character_data(character: Dictionary) -> void:
	if not character.has("starting_kit_path"):
		character["starting_kit_path"] = StartingKit.DEFAULT_PATH
		character["starting_kit_applied"] = true
	elif not character.has("starting_kit_applied"):
		character["starting_kit_applied"] = not str(character["starting_kit_path"]).is_empty()
	var talents = character.get("unlocked_talents", [])
	if not talents is Array:
		talents = []
	character["unlocked_talents"] = talents
	var skills = character.get("unlocked_skills", [])
	if not skills is Array:
		skills = []
	character["unlocked_skills"] = skills
	# Ranuras sin asignar en guardados anteriores; se descartan las que ya no
	# correspondan a una habilidad aprendida (p. ej. tras un respec).
	character["assigned_abilities"] = TalentCatalog.sanitize_assigned_abilities(character)
	character["talent_points"] = maxi(0, int(character.get("level", 1)) - talents.size())
	# Guardados anteriores al árbol no traen rama: asignar una válida del
	# arquetipo para que puedan elegir su raíz en vez de quedarse bloqueados.
	var tree_id := str(character.get("talent_tree_id", ""))
	if tree_id.is_empty() or TalentCatalog.get_tree(tree_id) == null:
		var available := TalentCatalog.get_tree_ids_for_archetype(str(character.get("archetype", "físico")))
		character["talent_tree_id"] = available[0] if not available.is_empty() else ""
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
	_normalize_character_data(characters[slot_index])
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
