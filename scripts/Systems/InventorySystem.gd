class_name InventorySystem
extends RefCounted

const DEFAULT_BAG_WEIGHT: float = 30.0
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

var inventory: Array = []
var chest: Array = []
var bag_weight_limit: float = DEFAULT_BAG_WEIGHT
var chest_weight_limit: float = DEFAULT_CHEST_WEIGHT

func _init() -> void:
	for slot_name in EQUIPMENT_SLOTS:
		equipped[slot_name] = null
	inventory = [
		ItemCatalog.create_item("potion_strength"),
		ItemCatalog.create_item("bandage"),
		ItemCatalog.create_item("potion_swiftness"),
		ItemCatalog.create_item("scroll_fire"),
	]
	inventory.append_array([
		ItemCatalog.create_item("helmet_iron"),
		ItemCatalog.create_item("armor_leather"),
		ItemCatalog.create_item("ring_ruby"),
		ItemCatalog.create_item("longbow"),
		ItemCatalog.create_item("wand"),
		ItemCatalog.create_item("staff"),
		ItemCatalog.create_item("hatchet"),
	])
	# Legacy alias: chest remains available to old callers, but both are one container.
	chest = inventory
	var belt_weapon = ItemCatalog.create_item("short_sword")
	var back_weapon = ItemCatalog.create_item("greatsword")
	equip_item(belt_weapon, "weapon_1_1")
	equip_item(back_weapon, "weapon_2_1")

func get_total_weight(items: Array) -> float:
	var total := 0.0
	for item in items:
		total += float(item.get("weight", 0.0))
	return total

func get_inventory_weight() -> float:
	return get_total_weight(inventory)

func get_chest_weight() -> float:
	return get_inventory_weight()

func can_add_to_inventory(item: Dictionary) -> bool:
	return item != null and get_inventory_weight() + float(item.get("weight", 0.0)) <= bag_weight_limit

func can_add_to_chest(item: Dictionary) -> bool:
	return item != null and get_inventory_weight() + float(item.get("weight", 0.0)) <= bag_weight_limit

func add_to_inventory(item: Dictionary) -> bool:
	if item == null:
		return false
	if can_add_to_inventory(item):
		inventory.append(item)
		return true
	return false

func add_to_chest(item: Dictionary) -> bool:
	return add_to_inventory(item)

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

func can_equip(item: Dictionary, slot_name: String) -> bool:
	if item == null or not slot_name in EQUIPMENT_SLOTS:
		return false
	var item_group = str(item.get("slot_type", "inventory"))
	var slot_group = get_slot_group(slot_name)
	var compatible_slot = item_group == slot_group or (item_group == "weapon" and slot_group in ["weapon_1", "weapon_2"])
	if not compatible_slot:
		return false
	var required_slots := int(item.get("occupied_slots", 1))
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

func equip_item(item: Dictionary, slot_name: String) -> bool:
	if not can_equip(item, slot_name):
		return false
	var group_slots: Array = []
	var slot_group = get_slot_group(slot_name)
	for candidate in EQUIPMENT_SLOTS:
		if get_slot_group(candidate) == slot_group:
			group_slots.append(candidate)
	var start_index := group_slots.find(slot_name)
	for offset in range(int(item.get("occupied_slots", 1))):
		equipped[group_slots[start_index + offset]] = item
	return true

func to_save_data() -> Dictionary:
	return {
		"inventory": inventory.duplicate(true),
		"equipped": equipped.duplicate(true),
		"bag_weight_limit": bag_weight_limit,
		"chest_weight_limit": chest_weight_limit,
	}

func load_save_data(save_data: Dictionary) -> bool:
	var saved_inventory = save_data.get("inventory", [])
	var saved_equipped = save_data.get("equipped", {})
	if not saved_inventory is Array or not saved_equipped is Dictionary:
		push_error("Saved inventory must contain inventory and equipped collections.")
		return false
	for item in saved_inventory:
		if not item is Dictionary:
			push_error("Saved inventory contains an invalid item.")
			return false

	var loaded_equipment: Dictionary = {}
	for slot_name in EQUIPMENT_SLOTS:
		var item = saved_equipped.get(slot_name, null)
		if item != null and not item is Dictionary:
			push_error("Saved equipment slot '%s' contains an invalid item." % slot_name)
			return false
		loaded_equipment[slot_name] = item
	inventory = saved_inventory.duplicate(true)
	chest = inventory
	equipped = loaded_equipment
	bag_weight_limit = maxf(0.0, float(save_data.get("bag_weight_limit", DEFAULT_BAG_WEIGHT)))
	chest_weight_limit = maxf(0.0, float(save_data.get("chest_weight_limit", DEFAULT_CHEST_WEIGHT)))
	return true

func unequip_slot(slot_name: String) -> Dictionary:
	var item = equipped.get(slot_name)
	if item == null:
		return {}
	for candidate in EQUIPMENT_SLOTS:
		if equipped[candidate] == item:
			equipped[candidate] = null
	return item

func get_slot_label(slot_name: String) -> String:
	return SLOT_LABELS.get(slot_name, slot_name)

func unequip(slot_name: String) -> Dictionary:
	return unequip_slot(slot_name)
