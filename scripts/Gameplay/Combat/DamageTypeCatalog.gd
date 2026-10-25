class_name DamageTypeCatalog
extends RefCounted

## Registro de tipos de daño. Escanea `res://resources/combat/damage_types/`
## para que añadir un tipo sea crear su `.tres`, sin `match` por id.

const TYPES_ROOT := "res://resources/combat/damage_types"
const FALLBACK_TYPE_ID := "bludgeoning"

static var _definitions: Dictionary = {}
static var _loaded: bool = false

static func reload() -> void:
	_definitions.clear()
	_loaded = false
	_ensure_loaded()

static func get_type(damage_type_id: String) -> DamageTypeDefinition:
	_ensure_loaded()
	return _definitions.get(damage_type_id) as DamageTypeDefinition

static func get_effective_type(damage_type_id: String) -> DamageTypeDefinition:
	var type := get_type(damage_type_id)
	if type != null:
		return type
	var fallback := get_type(FALLBACK_TYPE_ID)
	if fallback != null:
		push_warning("DamageTypeCatalog: tipo desconocido '%s'; se usa '%s'." % [damage_type_id, FALLBACK_TYPE_ID])
		return fallback
	# Último recurso para no romper una partida si faltan los recursos: un tipo
	# físico neutro y transitorio.
	var transient := DamageTypeDefinition.new()
	transient.id = damage_type_id if not damage_type_id.is_empty() else FALLBACK_TYPE_ID
	transient.name_key = "UI_DAMAGE_TYPE_UNKNOWN"
	transient.category = DamageTypeDefinition.CATEGORY_PHYSICAL
	transient.uses_armor = true
	return transient

static func has_type(damage_type_id: String) -> bool:
	return get_type(damage_type_id) != null

static func get_all_types() -> Array[DamageTypeDefinition]:
	_ensure_loaded()
	var types: Array[DamageTypeDefinition] = []
	for type in _definitions.values():
		types.append(type)
	types.sort_custom(func(a: DamageTypeDefinition, b: DamageTypeDefinition) -> bool: return a.id < b.id)
	return types

static func get_type_ids() -> Array[String]:
	var ids: Array[String] = []
	for type in get_all_types():
		ids.append(type.id)
	return ids

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_definitions.clear()
	_scan_directory(TYPES_ROOT)
	if _definitions.is_empty():
		push_error("DamageTypeCatalog: no se encontró ningún tipo en '%s'." % TYPES_ROOT)

static func _scan_directory(directory_path: String) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		push_error("DamageTypeCatalog: no se pudo abrir '%s'." % directory_path)
		return
	for file_name in directory.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var resource_path := directory_path.path_join(file_name)
		var resource := ResourceLoader.load(resource_path)
		if resource is DamageTypeDefinition:
			_register(resource as DamageTypeDefinition, resource_path)
	for subdirectory in directory.get_directories():
		_scan_directory(directory_path.path_join(subdirectory))

static func _register(definition: DamageTypeDefinition, resource_path: String) -> void:
	var errors := definition.validate()
	for error in errors:
		push_error("DamageTypeCatalog: '%s' (%s): %s." % [definition.id, resource_path, error])
	if _definitions.has(definition.id):
		push_error("DamageTypeCatalog: id duplicado '%s' en '%s'." % [definition.id, resource_path])
		return
	_definitions[definition.id] = definition
