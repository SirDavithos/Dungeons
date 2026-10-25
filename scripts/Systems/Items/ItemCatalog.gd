class_name ItemCatalog
extends RefCounted

## Registro de objetos. Escanea `res://resources/items/` y traduce un id a su
## `ItemDefinition`. Añadir un objeto consiste en crear su `.tres` y, si aplica,
## sus entradas de tienda, kit o loadout; no hay que editar ningún `match`.

const ITEMS_ROOT := "res://resources/items"
const SAVE_FORMAT_VERSION := 2

## Ids del catálogo anterior. Solo se usan al cargar partidas o loadouts
## antiguos; el contenido nuevo debe referenciar los ids nuevos.
const LEGACY_ALIASES := {
	"short_sword": "weapon_sword_short",
	"greatsword": "weapon_sword_great",
	"longbow": "weapon_bow_long",
	"wand": "weapon_wand_arcane",
	"staff": "weapon_staff_arcane",
	"hatchet": "weapon_axe_hand",
	"shield_wood": "shield_wooden",
	"helmet_iron": "armor_helmet_iron",
	"armor_leather": "armor_chest_leather",
	"bandage": "consumable_bandage",
	"potion_strength": "consumable_potion_strength",
	"potion_swiftness": "consumable_potion_swiftness",
	"scroll_fire": "consumable_scroll_fire",
	"ring_ruby": "accessory_ring_ruby",
}

static var _definitions: Dictionary = {}
static var _loaded: bool = false

static func reload() -> void:
	_definitions.clear()
	_loaded = false
	_ensure_loaded()

static func get_definition(item_id: String) -> ItemDefinition:
	_ensure_loaded()
	var resolved_id := resolve_id(item_id)
	return _definitions.get(resolved_id) as ItemDefinition

static func has_definition(item_id: String) -> bool:
	return get_definition(item_id) != null

static func resolve_id(item_id: String) -> String:
	_ensure_loaded()
	var normalized := item_id.strip_edges()
	if _definitions.has(normalized):
		return normalized
	return str(LEGACY_ALIASES.get(normalized, normalized))

static func get_all_definitions() -> Array[ItemDefinition]:
	_ensure_loaded()
	var definitions: Array[ItemDefinition] = []
	for definition in _definitions.values():
		definitions.append(definition)
	definitions.sort_custom(func(a: ItemDefinition, b: ItemDefinition) -> bool: return a.id < b.id)
	return definitions

static func get_item_ids() -> Array[String]:
	var ids: Array[String] = []
	for definition in get_all_definitions():
		ids.append(definition.id)
	return ids

static func create_instance(item_id: String) -> ItemInstance:
	var definition := get_definition(item_id)
	if definition == null:
		push_warning("ItemCatalog: no existe la definición '%s'." % item_id)
		return null
	var instance := ItemInstance.new()
	instance.definition = definition
	instance.definition_id = definition.id
	instance.durability = definition.max_durability
	instance.ammo = definition.ammo_capacity
	instance.quantity = 1
	return instance

## Acepta el formato nuevo ({definition_id, durability, ammo, quantity}) y el
## antiguo (diccionario completo con `id`, daño, durabilidad, etc.). Las
## faltiqueras añaden `contained_item` de forma anidada y se validan al cargar.
static func instance_from_save_dict(save_data: Dictionary) -> ItemInstance:
	var raw_id := str(save_data.get("definition_id", save_data.get("id", "")))
	var definition := get_definition(raw_id)
	if definition == null:
		push_warning("ItemCatalog: la partida guardada referencia un objeto desconocido '%s'." % raw_id)
		return null
	var instance := ItemInstance.new()
	instance.definition = definition
	instance.definition_id = definition.id
	instance.durability = clampi(int(save_data.get("durability", definition.max_durability)), 0, definition.max_durability)
	instance.ammo = clampi(int(save_data.get("ammo", definition.ammo_capacity)), 0, definition.ammo_capacity)
	instance.quantity = maxi(1, int(save_data.get("quantity", 1)))
	var contained_data = save_data.get("contained_item", null)
	if contained_data is Dictionary and instance.is_pouch():
		var contained := instance_from_save_dict(contained_data as Dictionary)
		if contained != null and instance.can_store_consumable(contained):
			instance.contained_item = contained
		else:
			push_warning("ItemCatalog: la faltiquera '%s' guardada tiene un contenido inválido." % definition.id)
	return instance

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_definitions.clear()
	_scan_directory(ITEMS_ROOT)

static func _scan_directory(directory_path: String) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		push_error("ItemCatalog: no se pudo abrir '%s'." % directory_path)
		return
	for file_name in directory.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var resource_path := directory_path.path_join(file_name)
		var resource := ResourceLoader.load(resource_path)
		if resource is ItemDefinition:
			_register(resource as ItemDefinition, resource_path)
	for subdirectory in directory.get_directories():
		_scan_directory(directory_path.path_join(subdirectory))

static func _register(definition: ItemDefinition, resource_path: String) -> void:
	var errors := definition.validate()
	for error in errors:
		push_error("ItemCatalog: '%s' (%s): %s." % [definition.id, resource_path, error])
	if _definitions.has(definition.id):
		push_error("ItemCatalog: id duplicado '%s' en '%s'." % [definition.id, resource_path])
		return
	_definitions[definition.id] = definition
