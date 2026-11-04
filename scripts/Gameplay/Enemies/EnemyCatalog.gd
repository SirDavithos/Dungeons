class_name EnemyCatalog
extends RefCounted

## Registro de enemigos. Escanea `res://resources/enemies/` y traduce un id a su
## `EnemyDefinition`. Añadir un enemigo consiste en crear su `.tres`, sin editar
## un `match` por id.

const ENEMIES_ROOT := "res://resources/enemies"

static var _definitions: Dictionary = {}
static var _loaded: bool = false

static func get_definition(enemy_id: String) -> EnemyDefinition:
	_ensure_loaded()
	return _definitions.get(enemy_id.strip_edges()) as EnemyDefinition

static func has_definition(enemy_id: String) -> bool:
	return get_definition(enemy_id) != null

static func get_all_definitions() -> Array[EnemyDefinition]:
	_ensure_loaded()
	var definitions: Array[EnemyDefinition] = []
	for definition in _definitions.values():
		definitions.append(definition)
	definitions.sort_custom(func(a: EnemyDefinition, b: EnemyDefinition) -> bool: return a.id < b.id)
	return definitions

static func get_enemy_ids() -> Array[String]:
	var ids: Array[String] = []
	for definition in get_all_definitions():
		ids.append(definition.id)
	return ids

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_definitions.clear()
	_scan_directory(ENEMIES_ROOT)

static func _scan_directory(directory_path: String) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		push_error("EnemyCatalog: no se pudo abrir '%s'." % directory_path)
		return
	for file_name in directory.get_files():
		if not file_name.ends_with(".tres"):
			continue
			continue
		var resource_path := directory_path.path_join(file_name)
		var resource := ResourceLoader.load(resource_path)
		if resource is EnemyDefinition:
			_register(resource as EnemyDefinition, resource_path)
	for subdirectory in directory.get_directories():
		_scan_directory(directory_path.path_join(subdirectory))

static func _register(definition: EnemyDefinition, resource_path: String) -> void:
	for error in definition.validate():
		push_error("EnemyCatalog: '%s' (%s): %s." % [definition.id, resource_path, error])
	if _definitions.has(definition.id):
		push_error("EnemyCatalog: id duplicado '%s' en '%s'." % [definition.id, resource_path])
		return
	_definitions[definition.id] = definition
