class_name InventorySystem
extends RefCounted

## Cofre y equipo de un personaje. El cofre es el único contenedor de objetos:
## sustituye al antiguo inventario de personaje y absorbe sus objetos al cargar
## guardados anteriores. Solo manipula `ItemInstance`; los datos inmutables se
## consultan en la definición del catálogo. Las faltiqueras equipadas en
## `belt_*` guardan un consumible en `contained_item`; `get_quick_consumables()`
## es la única fuente del inventario rápido y nunca lee el cofre.

const DEFAULT_CHEST_WEIGHT: float = 80.0
const EQUIPMENT_SLOTS: Array = ["head", "body", "arms", "boots", "weapon_1_1", "weapon_1_2", "weapon_2_1", "weapon_2_2", "belt_1", "belt_2", "belt_3", "necklace", "ring_1", "ring_2"]
const SLOT_LABELS: Dictionary = {
	"head": "Cabeza", "body": "Cuerpo", "arms": "Brazos", "boots": "Botas",
	"weapon_1_1": "Arma 1 (cintura)", "weapon_1_2": "Arma 1 (cintura)",
	"weapon_2_1": "Arma 2 (espalda)", "weapon_2_2": "Arma 2 (espalda)",
	"belt_1": "Cinturón", "belt_2": "Cinturón", "belt_3": "Cinturón",
	"necklace": "Cuello", "ring_1": "Dedo", "ring_2": "Dedo",
}

var equipped: Dictionary = {}
var chest: Array[ItemInstance] = []
var chest_weight_limit: float = DEFAULT_CHEST_WEIGHT

func _init(starting_kit: StartingKit = null) -> void:
	for slot_name in EQUIPMENT_SLOTS:
		equipped[slot_name] = null
	if starting_kit != null:
		apply_starting_kit(starting_kit)

func apply_starting_kit(starting_kit: StartingKit) -> void:
	for item_id in starting_kit.item_ids:
		var item := ItemCatalog.create_instance(item_id)
		if item == null:
			push_error("InventorySystem: el kit '%s' referencia un objeto desconocido '%s'." % [starting_kit.id, item_id])
			continue
		chest.append(item)
	for slot_name in starting_kit.equipped:
		var item := ItemCatalog.create_instance(str(starting_kit.equipped[slot_name]))
		if item == null:
			push_error("InventorySystem: el kit '%s' equipa un objeto desconocido en '%s'." % [starting_kit.id, str(slot_name)])
			continue
		if not equip_item(item, str(slot_name)):
			push_warning("InventorySystem: no se pudo equipar '%s' en '%s'." % [item.definition_id, str(slot_name)])
	for slot_name in starting_kit.pouch_contents:
		var item := ItemCatalog.create_instance(str(starting_kit.pouch_contents[slot_name]))
		if item == null:
			push_error("InventorySystem: el kit '%s' carga un objeto desconocido en la faltiquera '%s'." % [starting_kit.id, str(slot_name)])
			continue
		if not add_to_chest(item):
			push_error("InventorySystem: no hay espacio para cargar '%s' en la faltiquera '%s'." % [item.definition_id, str(slot_name)])
			continue
		if not load_pouch(str(slot_name), item):
			push_warning("InventorySystem: '%s' queda en el cofre; la faltiquera '%s' no lo acepta." % [item.definition_id, str(slot_name)])

func get_total_weight(items: Array) -> float:
	var total := 0.0
	for item in items:
		if item is ItemInstance:
			total += (item as ItemInstance).get_weight()
	return total

func get_chest_weight() -> float:
	return get_total_weight(chest)

func can_add_to_chest(item: ItemInstance) -> bool:
	return item != null and get_chest_weight() + item.get_weight() <= chest_weight_limit

func add_to_chest(item: ItemInstance) -> bool:
	if item == null:
		return false
	if can_add_to_chest(item):
		chest.append(item)
		return true
	return false

func get_slot_group(slot_name: String) -> String:
	if slot_name.begins_with("weapon_1"):
		return "weapon_1"
	if slot_name.begins_with("weapon_2"):
		return "weapon_2"
	if slot_name.begins_with("belt"):
		return "belt"
	if slot_name.begins_with("ring"):
		return "ring"
	return slot_name

func can_equip(item: ItemInstance, slot_name: String) -> bool:
	if not can_replace(item, slot_name):
		return false
	for slot_name_in_range in _slot_range(item, slot_name):
		if equipped.get(slot_name_in_range) != null:
			return false
	return true

## Como `can_equip`, pero ignorando lo que ya ocupa esas ranuras: el intercambio
## lo retira antes. Devuelve si el objeto cabe en el rango de ranuras.
func can_replace(item: ItemInstance, slot_name: String) -> bool:
	if item == null or not slot_name in EQUIPMENT_SLOTS:
		return false
	var item_group := item.get_slot_type()
	var slot_group := get_slot_group(slot_name)
	var compatible_slot = item_group == slot_group or (item_group == "weapon" and slot_group in ["weapon_1", "weapon_2"])
	return compatible_slot and _slot_range(item, slot_name).size() == item.get_occupied_slots()

## Coloca `item` retirando lo que ocupe sus ranuras y devuelve lo retirado. Si
## no encaja devuelve `null` y no cambia nada.
func replace_in_slot(item: ItemInstance, slot_name: String) -> Variant:
	if not can_replace(item, slot_name):
		return null
	var removed: Array[ItemInstance] = []
	var removed_slots: Array = []
	for slot_name_in_range in _slot_range(item, slot_name):
		var occupant := equipped.get(slot_name_in_range) as ItemInstance
		if occupant == null or removed.has(occupant):
			continue
		removed.append(occupant)
		removed_slots.append(_first_slot_of(occupant))
	for removed_slot in removed_slots:
		unequip_slot(str(removed_slot))
	if not equip_item(item, slot_name):
		for index in range(removed.size()):
			equip_item(removed[index], str(removed_slots[index]))
		return null
	return removed

## Ranuras que ocuparía `item` empezando en `slot_name`; vacío si no caben.
func _slot_range(item: ItemInstance, slot_name: String) -> Array:
	var group_slots := _group_slots(get_slot_group(slot_name))
	var start_index := group_slots.find(slot_name)
	if start_index < 0 or start_index + item.get_occupied_slots() > group_slots.size():
		return []
	return group_slots.slice(start_index, start_index + item.get_occupied_slots())

func _group_slots(slot_group: String) -> Array:
	var slots: Array = []
	for slot_name in EQUIPMENT_SLOTS:
		if get_slot_group(str(slot_name)) == slot_group:
			slots.append(str(slot_name))
	return slots

func _first_slot_of(item: ItemInstance) -> String:
	for slot_name in EQUIPMENT_SLOTS:
		if equipped.get(slot_name) == item:
			return str(slot_name)
	return ""

func equip_item(item: ItemInstance, slot_name: String) -> bool:
	if not can_equip(item, slot_name):
		return false
	var group_slots := _group_slots(get_slot_group(slot_name))
	var start_index := group_slots.find(slot_name)
	for offset in range(item.get_occupied_slots()):
		equipped[group_slots[start_index + offset]] = item
	return true

## Faltiqueras equipadas en las tres ranuras de cinturón, en orden.
func get_equipped_pouches() -> Array[ItemInstance]:
	var pouches: Array[ItemInstance] = []
	for slot_name in EQUIPMENT_SLOTS:
		if get_slot_group(str(slot_name)) != "belt":
			continue
		var pouch := equipped.get(slot_name) as ItemInstance
		if pouch != null and pouch.is_pouch() and not pouches.has(pouch):
			pouches.append(pouch)
	return pouches

func get_pouch_in_slot(slot_name: String) -> ItemInstance:
	if get_slot_group(slot_name) != "belt":
		return null
	var pouch := equipped.get(slot_name) as ItemInstance
	return pouch if pouch != null and pouch.is_pouch() else null

## Consumibles que el inventario rápido puede usar. Nunca lee el cofre.
func get_quick_consumables() -> Array[ItemInstance]:
	var consumables: Array[ItemInstance] = []
	for pouch in get_equipped_pouches():
		if pouch.contained_item != null:
			consumables.append(pouch.contained_item)
	return consumables

## Primera faltiquera equipada y vacía que acepta este consumible.
func get_first_pouch_slot_for(consumable: ItemInstance) -> String:
	for slot_name in EQUIPMENT_SLOTS:
		if get_slot_group(str(slot_name)) != "belt":
			continue
		var pouch := get_pouch_in_slot(str(slot_name))
		if pouch != null and pouch.can_store_consumable(consumable):
			return str(slot_name)
	return ""

## Carga un consumible del cofre en la faltiquera indicada. La operación es
## atómica: si la faltiquera no lo acepta o ya está llena, el cofre no cambia.
func load_pouch(slot_name: String, consumable: ItemInstance) -> bool:
	var pouch := get_pouch_in_slot(slot_name)
	if pouch == null or not pouch.can_store_consumable(consumable):
		return false
	var chest_index := chest.find(consumable)
	if chest_index < 0:
		return false
	if not pouch.store_consumable(consumable):
		return false
	chest.remove_at(chest_index)
	return true

## Devuelve el contenido de una faltiquera al cofre. La faltiquera sigue
## equipada y vacía; si el cofre no tiene capacidad, no se modifica nada.
func unload_pouch(slot_name: String) -> bool:
	var pouch := get_pouch_in_slot(slot_name)
	if pouch == null or pouch.contained_item == null:
		return false
	var consumable := pouch.contained_item
	if not can_add_to_chest(consumable):
		return false
	pouch.take_consumable()
	chest.append(consumable)
	return true

## Gasta el consumible contenido en la faltiquera que lo lleva. No toca el
## cofre: el objeto equipado se consume y desaparece.
func consume_pouch_item(item: ItemInstance) -> bool:
	for pouch in get_equipped_pouches():
		if pouch.contained_item == item:
			pouch.take_consumable()
			return true
	return false

func to_save_data() -> Dictionary:
	var saved_chest: Array = []
	for item in chest:
		saved_chest.append(item.to_save_dict())
	var saved_equipped: Dictionary = {}
	for slot_name in EQUIPMENT_SLOTS:
		var item := equipped.get(slot_name) as ItemInstance
		if item != null:
			saved_equipped[slot_name] = item.to_save_dict()
		else:
			saved_equipped[slot_name] = null
	return {
		"format": ItemCatalog.SAVE_FORMAT_VERSION,
		"chest": saved_chest,
		"equipped": saved_equipped,
		"chest_weight_limit": chest_weight_limit,
	}

func validate_network_save_data(save_data: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var allowed_keys := ["format", "chest", "equipped", "chest_weight_limit"]
	for key in save_data.keys():
		if not allowed_keys.has(str(key)):
			errors.append("unsupported inventory field '%s'" % str(key))
	if typeof(save_data.get("format", null)) != TYPE_INT or int(save_data["format"]) != ItemCatalog.SAVE_FORMAT_VERSION:
		errors.append("unsupported inventory format")
	var saved_chest = save_data.get("chest", null)
	var saved_equipped = save_data.get("equipped", null)
	if not saved_chest is Array:
		errors.append("chest must be an array")
	elif saved_chest.size() > 1000:
		errors.append("chest contains too many items")
	if not saved_equipped is Dictionary:
		errors.append("equipped must be a dictionary")
	var limit_value: Variant = save_data.get("chest_weight_limit", null)
	if typeof(limit_value) not in [TYPE_INT, TYPE_FLOAT]:
		errors.append("chest_weight_limit must be numeric")
		return errors
	var limit := float(limit_value)
	if not is_finite(limit) or limit <= 0.0 or limit > DEFAULT_CHEST_WEIGHT:
		errors.append("chest_weight_limit is outside the supported range")
	if not saved_chest is Array or not saved_equipped is Dictionary:
		return errors

	var chest_weight := 0.0
	if saved_chest.size() > 1000:
		return errors
	for index in range(saved_chest.size()):
		var entry: Variant = saved_chest[index]
		errors.append_array(_validate_network_item_entry(entry, "chest[%d]" % index))
		chest_weight += _network_item_weight(entry)
	if chest_weight > limit + 0.001:
		errors.append("chest exceeds its weight limit")

	var equipment := saved_equipped as Dictionary
	for slot_name in equipment.keys():
		if not EQUIPMENT_SLOTS.has(str(slot_name)):
			errors.append("unknown equipment slot '%s'" % str(slot_name))
	for slot_name in EQUIPMENT_SLOTS:
		if not equipment.has(slot_name):
			errors.append("missing equipment slot '%s'" % slot_name)
			continue
		var entry: Variant = equipment[slot_name]
		if entry == null:
			continue
		errors.append_array(_validate_network_item_entry(entry, "equipped.%s" % slot_name))
		if not entry is Dictionary:
			continue
		var definition := ItemCatalog.get_definition(str(entry.get("definition_id", "")))
		if definition == null:
			continue
		var item_group := definition.slot_type
		var slot_group := get_slot_group(slot_name)
		var compatible := item_group == slot_group or (
			item_group == "weapon" and slot_group in ["weapon_1", "weapon_2"]
		)
		if not compatible:
			errors.append("item '%s' is incompatible with slot '%s'" % [definition.id, slot_name])
		var group_slots := _get_slot_group_list(slot_name)
		var start_index := group_slots.find(slot_name)
		var required_slots := definition.occupied_slots
		if required_slots > 1 and start_index > 0:
			var previous_entry: Variant = equipment.get(group_slots[start_index - 1], null)
			if previous_entry is Dictionary and _network_item_signature(previous_entry) == _network_item_signature(entry):
				continue
		if start_index < 0 or start_index + required_slots > group_slots.size():
			errors.append("item '%s' does not fit in slot '%s'" % [definition.id, slot_name])
			continue
		for offset in range(1, required_slots):
			var occupied_slot: String = group_slots[start_index + offset]
			var occupied_entry: Variant = equipment.get(occupied_slot, null)
			if not occupied_entry is Dictionary or _network_item_signature(occupied_entry) != _network_item_signature(entry):
				errors.append("two-handed item '%s' has inconsistent occupied slots" % definition.id)

	return errors

func has_same_items_and_state_as(other: InventorySystem) -> bool:
	if other == null or not is_equal_approx(chest_weight_limit, other.chest_weight_limit):
		return false
	var own_signatures := _get_inventory_item_signatures()
	var other_signatures := other._get_inventory_item_signatures()
	own_signatures.sort()
	other_signatures.sort()
	return own_signatures == other_signatures

func _get_inventory_item_signatures() -> Array[String]:
	var signatures: Array[String] = []
	for item in chest:
		if item != null:
			_append_item_instance_signatures(item, signatures)
	var seen: Dictionary = {}
	for item_value in equipped.values():
		var item := item_value as ItemInstance
		if item == null or seen.has(item.get_instance_id()):
			continue
		seen[item.get_instance_id()] = true
		_append_item_instance_signatures(item, signatures)
	return signatures

func _append_item_instance_signatures(item: ItemInstance, signatures: Array[String]) -> void:
	signatures.append(_item_instance_signature(item))
	if item.contained_item != null:
		_append_item_instance_signatures(item.contained_item, signatures)

func _item_instance_signature(item: ItemInstance) -> String:
	return "%s|%d|%d|%d" % [
		item.definition_id,
		item.durability,
		item.ammo,
		item.quantity,
	]

func _validate_network_item_entry(entry: Variant, path: String, depth: int = 0) -> PackedStringArray:
	var errors := PackedStringArray()
	if depth > 1:
		errors.append("%s exceeds the allowed pouch nesting depth" % path)
		return errors
	if not entry is Dictionary:
		errors.append("%s must be an item dictionary" % path)
		return errors
	var data := entry as Dictionary
	var allowed_keys := ["definition_id", "durability", "ammo", "quantity", "contained_item"]
	for key in data.keys():
		if not allowed_keys.has(str(key)):
			errors.append("%s contains unsupported field '%s'" % [path, str(key)])
	var raw_id: Variant = data.get("definition_id", null)
	if typeof(raw_id) != TYPE_STRING or str(raw_id).is_empty():
		errors.append("%s has no definition_id" % path)
		return errors
	var definition := ItemCatalog.get_definition(str(raw_id))
	if definition == null:
		errors.append("%s references unknown item '%s'" % [path, str(raw_id)])
		return errors
	for numeric_field in ["durability", "ammo", "quantity"]:
		var raw_value: Variant = data.get(numeric_field, null)
		if typeof(raw_value) != TYPE_INT:
			errors.append("%s.%s must be an integer" % [path, numeric_field])
	if typeof(data.get("durability", null)) == TYPE_INT:
		var durability := int(data["durability"])
		if durability < 0 or durability > definition.max_durability:
			errors.append("%s has invalid durability" % path)
	if typeof(data.get("ammo", null)) == TYPE_INT:
		var ammo := int(data["ammo"])
		if ammo < 0 or ammo > definition.ammo_capacity:
			errors.append("%s has invalid ammo" % path)
	if typeof(data.get("quantity", null)) == TYPE_INT:
		var quantity := int(data["quantity"])
		if quantity < 1 or quantity > 1000000:
			errors.append("%s has invalid quantity" % path)
	var contained: Variant = data.get("contained_item", null)
	if contained != null:
		if not definition.is_pouch():
			errors.append("%s is not a pouch but has contained_item" % path)
		elif not contained is Dictionary:
			errors.append("%s.contained_item must be an item dictionary" % path)
		else:
			errors.append_array(_validate_network_item_entry(contained, "%s.contained_item" % path, depth + 1))
			var contained_definition := ItemCatalog.get_definition(str((contained as Dictionary).get("definition_id", "")))
			if contained_definition != null and not _pouch_accepts_definition(definition, contained_definition):
				errors.append("%s contains an incompatible consumable" % path)
	return errors

func _pouch_accepts_definition(pouch: ItemDefinition, contained: ItemDefinition) -> bool:
	match pouch.pouch_category:
		ItemDefinition.POUCH_CATEGORY_BANDAGE:
			return contained.item_type == ItemDefinition.TYPE_BANDAGE
		ItemDefinition.POUCH_CATEGORY_POTION_SCROLL:
			return contained.item_type in [ItemDefinition.TYPE_POTION, ItemDefinition.TYPE_SCROLL]
	return false

func _network_item_weight(entry: Variant, depth: int = 0) -> float:
	if depth > 1:
		return 0.0
	if not entry is Dictionary:
		return 0.0
	var data := entry as Dictionary
	var definition := ItemCatalog.get_definition(str(data.get("definition_id", "")))
	if definition == null:
		return 0.0
	var weight := definition.weight * float(maxi(1, int(data.get("quantity", 1))))
	var contained: Variant = data.get("contained_item", null)
	if contained != null:
		weight += _network_item_weight(contained, depth + 1)
	return weight

func _network_item_signature(entry: Dictionary) -> String:
	return "%s|%d|%d|%d|%s" % [
		str(entry.get("definition_id", "")),
		int(entry.get("durability", 0)),
		int(entry.get("ammo", 0)),
		int(entry.get("quantity", 1)),
		_network_item_signature(entry.get("contained_item", {}) as Dictionary)
		if entry.get("contained_item", null) is Dictionary else "",
	]

func load_save_data(save_data: Dictionary) -> bool:
	var has_chest := save_data.has("chest")
	var has_legacy_inventory := save_data.has("inventory")
	var saved_chest = save_data.get("chest", [])
	# Migración: los guardados anteriores tenían un inventario de personaje
	# separado. Sus objetos pasan al cofre, que queda como único contenedor.
	var saved_inventory = save_data.get("inventory", [])
	var saved_equipped = save_data.get("equipped", {})
	if not saved_chest is Array or not saved_inventory is Array or not saved_equipped is Dictionary:
		push_error("Saved character state must contain chest, inventory (legacy) and equipped collections.")
		return false

	var loaded_chest: Array[ItemInstance] = []
	if not has_chest and not has_legacy_inventory:
		# Guardado incompleto sin lista de objetos: conserva el cofre actual
		# (por ejemplo, el kit inicial) en lugar de vaciarlo.
		loaded_chest = chest.duplicate()
	else:
		for saved_item in saved_chest:
			var instance := _instance_from_save_entry(saved_item)
			if instance == null:
				push_error("Saved chest contains an invalid item.")
				return false
			loaded_chest.append(instance)
		for saved_item in saved_inventory:
			var instance := _instance_from_save_entry(saved_item)
			if instance == null:
				push_error("Saved legacy inventory contains an invalid item.")
				return false
			loaded_chest.append(instance)

	var loaded_equipment: Dictionary = {}
	for slot_name in EQUIPMENT_SLOTS:
		if loaded_equipment.has(slot_name):
			continue
		loaded_equipment[slot_name] = null
		var saved_item = saved_equipped.get(slot_name, null)
		if saved_item == null:
			continue
		var instance := _instance_from_save_entry(saved_item)
		if instance == null:
			push_error("Saved equipment slot '%s' contains an invalid item." % slot_name)
			return false
		loaded_equipment[slot_name] = instance
		# Un objeto de dos huecos se guarda en ambos; al cargar comparten instancia
		# para que desgaste, munición y desequipado sigan siendo coherentes.
		var group_slots := _get_slot_group_list(slot_name)
		var start_index := group_slots.find(slot_name)
		var required_slots := instance.get_occupied_slots()
		if start_index >= 0 and start_index + required_slots <= group_slots.size():
			for offset in range(1, required_slots):
				loaded_equipment[group_slots[start_index + offset]] = instance

	chest = loaded_chest
	equipped = loaded_equipment
	chest_weight_limit = maxf(0.0, float(save_data.get("chest_weight_limit", DEFAULT_CHEST_WEIGHT)))
	# Migración: las instancias rotas de guardados anteriores se destruyen.
	destroy_broken_items()
	return true

func _instance_from_save_entry(entry: Variant) -> ItemInstance:
	if entry is ItemInstance:
		return entry as ItemInstance
	if entry is Dictionary:
		return ItemCatalog.instance_from_save_dict(entry as Dictionary)
	return null

func _get_slot_group_list(slot_name: String) -> Array:
	var group := get_slot_group(slot_name)
	var slots: Array = []
	for candidate in EQUIPMENT_SLOTS:
		if get_slot_group(candidate) == group:
			slots.append(candidate)
	return slots

func unequip_slot(slot_name: String) -> ItemInstance:
	var item := equipped.get(slot_name) as ItemInstance
	if item == null:
		return null
	for candidate in EQUIPMENT_SLOTS:
		if equipped[candidate] == item:
			equipped[candidate] = null
	return item

func get_slot_label(slot_name: String) -> String:
	return SLOT_LABELS.get(slot_name, slot_name)

func unequip(slot_name: String) -> ItemInstance:
	return unequip_slot(slot_name)

## Destruye una instancia en todos sus huecos y contenedores: al romperse no
## queda objeto roto ni reparable, y sus slots quedan libres. Devuelve si
## había algo que quitar.
func destroy_item(item: ItemInstance) -> bool:
	if item == null:
		return false
	var removed := false
	for slot_name in equipped.keys():
		if equipped[slot_name] == item:
			equipped[slot_name] = null
			removed = true
	while chest.has(item):
		chest.erase(item)
		removed = true
	for container_value in equipped.values():
		var container := container_value as ItemInstance
		if container != null and container.contained_item == item:
			container.contained_item = null
			removed = true
	for container_item in chest:
		if container_item.contained_item == item:
			container_item.contained_item = null
			removed = true
	return removed

## Barrido de rotura: destruye toda instancia equipada o en el cofre que haya
## llegado a durabilidad cero. Lo usan las rutas que degradan y la carga de
## guardados (migración de instancias rotas anteriores).
func destroy_broken_items() -> int:
	var candidates: Array[ItemInstance] = []
	for item_value in equipped.values():
		var item := item_value as ItemInstance
		if item != null and item.is_broken() and not candidates.has(item):
			candidates.append(item)
	for item in chest:
		if item.is_broken() and not candidates.has(item):
			candidates.append(item)
	var destroyed := 0
	for item in candidates:
		if destroy_item(item):
			destroyed += 1
	return destroyed
