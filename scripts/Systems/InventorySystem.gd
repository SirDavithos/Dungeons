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

## Aplica el loadout de un perfil nuevo reutilizando las instancias que ya
## existan en el cofre o en el equipo. El equipo reemplazado vuelve al cofre.
## Debe llamarse solo al crear el inventario inicial, nunca al entrar en misión.
func apply_initial_loadout(loadout: Dictionary) -> void:
	if loadout.is_empty():
		return
	var cleared_groups: Dictionary = {}
	for raw_slot in loadout:
		var slot_name := str(raw_slot)
		if not slot_name in EQUIPMENT_SLOTS:
			push_warning("InventorySystem: el loadout usa una ranura desconocida '%s'." % slot_name)
			continue
		var group := get_slot_group(slot_name)
		if not cleared_groups.has(group):
			cleared_groups[group] = _clear_group_to_chest(group)
	for raw_slot in loadout:
		var slot_name := str(raw_slot)
		if not slot_name in EQUIPMENT_SLOTS:
			continue
		var group := get_slot_group(slot_name)
		if not bool(cleared_groups.get(group, false)):
			push_warning("InventorySystem: no hay espacio en el cofre para liberar el grupo '%s'; se omite esa parte del loadout." % group)
			continue
		var item_id := ItemCatalog.resolve_id(str(loadout[raw_slot]))
		var item := _take_from_chest_by_definition(item_id)
		var created := false
		if item == null:
			item = ItemCatalog.create_instance(item_id)
			created = true
		if item == null:
			continue
		if not can_equip(item, slot_name):
			if not created and not add_to_chest(item):
				push_error("InventorySystem: no se pudo devolver '%s' al cofre tras rechazar el loadout." % item_id)
			push_warning("InventorySystem: no se pudo equipar '%s' en '%s'." % [item_id, slot_name])
			continue
		equip_item(item, slot_name)

func _clear_group_to_chest(group: String) -> bool:
	var group_items: Array[ItemInstance] = []
	for slot_name in _get_slot_group_list(group):
		var item := equipped.get(slot_name) as ItemInstance
		if item != null and not group_items.has(item):
			group_items.append(item)
	if group_items.is_empty():
		return true
	if get_chest_weight() + get_total_weight(group_items) > chest_weight_limit:
		return false
	for slot_name in _get_slot_group_list(group):
		equipped[slot_name] = null
	for item in group_items:
		chest.append(item)
	return true

func _take_from_chest_by_definition(item_id: String) -> ItemInstance:
	var normalized_id := ItemCatalog.resolve_id(item_id)
	for index in range(chest.size()):
		var item := chest[index]
		if item != null and item.definition_id == normalized_id:
			chest.remove_at(index)
			return item
	return null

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
	if item == null or not slot_name in EQUIPMENT_SLOTS:
		return false
	var item_group := item.get_slot_type()
	var slot_group := get_slot_group(slot_name)
	var compatible_slot = item_group == slot_group or (item_group == "weapon" and slot_group in ["weapon_1", "weapon_2"])
	if not compatible_slot:
		return false
	var required_slots := item.get_occupied_slots()
	var group_slots: Array = []
	for candidate in EQUIPMENT_SLOTS:
		if get_slot_group(candidate) == slot_group:
			group_slots.append(candidate)
	var start_index := group_slots.find(slot_name)
	if start_index < 0 or start_index + required_slots > group_slots.size():
		return false
	for offset in range(required_slots):
		if equipped[group_slots[start_index + offset]] != null:
			return false
	return true

func equip_item(item: ItemInstance, slot_name: String) -> bool:
	if not can_equip(item, slot_name):
		return false
	var group_slots: Array = []
	var slot_group := get_slot_group(slot_name)
	for candidate in EQUIPMENT_SLOTS:
		if get_slot_group(candidate) == slot_group:
			group_slots.append(candidate)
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
