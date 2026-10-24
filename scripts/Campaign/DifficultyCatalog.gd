class_name DifficultyCatalog
extends RefCounted

const DifficultyDefinitionResource = preload("res://scripts/Campaign/Data/DifficultyDefinition.gd")
const DIFFICULTY_DIRECTORY: String = "res://resources/difficulties"
const DEFAULT_ID: StringName = &"normal"
## Valores guardados por versiones anteriores que ya no existen.
const LEGACY_ALIASES: Dictionary = {
	"hard": "advanced",
}

## Perfiles de dificultad ordenados por número de sellos. Añadir un perfil es
## crear su `.tres` en `resources/difficulties/`; no hace falta tocar la UI.
static func get_difficulties() -> Array[DifficultyDefinition]:
	var difficulties: Array[DifficultyDefinition] = []
	var directory := DirAccess.open(DIFFICULTY_DIRECTORY)
	if directory == null:
		push_error("DifficultyCatalog: no se pudo abrir '%s'." % DIFFICULTY_DIRECTORY)
		return difficulties
	var file_names := directory.get_files()
	file_names.sort()
	for file_name in file_names:
		if not file_name.ends_with(".tres"):
			continue
		var difficulty := ResourceLoader.load(DIFFICULTY_DIRECTORY + "/" + file_name) as DifficultyDefinition
		if difficulty != null:
			difficulties.append(difficulty)
	difficulties.sort_custom(func(a: DifficultyDefinition, b: DifficultyDefinition) -> bool:
		return a.seal_count < b.seal_count
	)
	return difficulties

static func get_difficulty(difficulty_id: StringName) -> DifficultyDefinition:
	for difficulty in get_difficulties():
		if difficulty.id == difficulty_id:
			return difficulty
	return null

static func difficulty_name(difficulty: DifficultyDefinition) -> String:
	if difficulty == null or difficulty.name_key.is_empty():
		return ""
	return TranslationServer.translate(difficulty.name_key)

## Devuelve un id válido del catálogo. Traduce alias antiguos (`hard`) y cae en
## la dificultad por defecto si el valor guardado ya no existe.
static func normalize_id(difficulty_id: String) -> String:
	var candidate := StringName(LEGACY_ALIASES.get(difficulty_id, difficulty_id))
	if get_difficulty(candidate) != null:
		return String(candidate)
	return String(DEFAULT_ID)

static func get_default() -> DifficultyDefinition:
	var default_difficulty := get_difficulty(DEFAULT_ID)
	if default_difficulty != null:
		return default_difficulty
	var difficulties := get_difficulties()
	return difficulties[0] if not difficulties.is_empty() else null
