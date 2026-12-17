class_name AbilityCatalog
extends RefCounted

## Registro de habilidades activas. Escanea `res://resources/abilities/` igual
## que TalentCatalog escanea los talentos: añadir una habilidad es crear su
## `.tres`, concederla desde un talento y añadir sus filas de `ui.csv`.

const ABILITIES_ROOT := "res://resources/abilities"

static var _definitions: Dictionary = {}
static var _loaded: bool = false

static func reload() -> void:
	_definitions.clear()
	_loaded = false
	_ensure_loaded()

static func get_definition(ability_id: String) -> AbilityDefinition:
	_ensure_loaded()
	return _definitions.get(ability_id) as AbilityDefinition

static func has_definition(ability_id: String) -> bool:
	return get_definition(ability_id) != null

static func get_all() -> Array[AbilityDefinition]:
	_ensure_loaded()
	var definitions: Array[AbilityDefinition] = []
	for definition in _definitions.values():
		definitions.append(definition)
	definitions.sort_custom(func(a: AbilityDefinition, b: AbilityDefinition) -> bool:
		return a.id < b.id
	)
	return definitions

static func get_display_name(ability_id: String) -> String:
	var definition := get_definition(ability_id)
	return definition.get_display_name() if definition != null else ability_id

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_definitions.clear()
	_scan_directory(ABILITIES_ROOT)

static func _scan_directory(directory_path: String) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		push_error("AbilityCatalog: no se pudo abrir '%s'." % directory_path)
		return
	for file_name in directory.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var resource_path := directory_path.path_join(file_name)
		var resource := ResourceLoader.load(resource_path)
		if resource is AbilityDefinition:
			_register(resource as AbilityDefinition, resource_path)
	for subdirectory in directory.get_directories():
		_scan_directory(directory_path.path_join(subdirectory))

static func _register(definition: AbilityDefinition, resource_path: String) -> void:
	for error in definition.validate():
		push_error("AbilityCatalog: '%s' (%s): %s." % [definition.id, resource_path, error])
	if _definitions.has(definition.id):
		push_error("AbilityCatalog: id duplicado '%s' en '%s'." % [definition.id, resource_path])
		return
	_definitions[definition.id] = definition
