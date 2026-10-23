class_name ItemCatalog
extends RefCounted

static func get_item_name_translation_key(item_id: String) -> String:
	var name_keys: Dictionary = {
		"short_sword": "UI_ITEM_SHORT_SWORD",
		"greatsword": "UI_ITEM_GREATSWORD",
		"longbow": "UI_ITEM_LONGBOW",
		"wand": "UI_ITEM_WAND",
		"staff": "UI_ITEM_STAFF",
		"hatchet": "UI_ITEM_HATCHET",
		"shield_wood": "UI_ITEM_WOODEN_SHIELD",
		"helmet_iron": "UI_ITEM_IRON_HELMET",
		"armor_leather": "UI_ITEM_LEATHER_ARMOR",
		"bandage": "UI_ITEM_BANDAGE",
		"potion_strength": "UI_ITEM_STRENGTH_POTION",
		"potion_swiftness": "UI_ITEM_SWIFTNESS_POTION",
		"scroll_fire": "UI_ITEM_FIRE_SCROLL",
		"ring_ruby": "UI_ITEM_RUBY_RING",
	}
	return str(name_keys.get(item_id, ""))

static func create_item(item_id: String) -> Dictionary:
	match item_id:
		"short_sword":
			return ItemData.create(item_id, "Espada corta", "weapon", "weapon", 2.5, Color(0.15, 0.65, 0.95), 1, 4.0, 1.25, 0.0, 80, 45)
		"greatsword":
			return ItemData.create(item_id, "Mandoble", "weapon", "weapon_2", 7.5, Color(0.95, 0.45, 0.12), 2, 10.0, 0.8, 0.0, 120, 90)
		"longbow":
			return ItemData.create(item_id, "Arco largo", "weapon", "weapon", 2.5, Color(0.55, 0.34, 0.17), 1, 8.0, 1.0, 0.0, 80, 65, {}, 18.0, "bow", 15)
		"wand":
			return ItemData.create(item_id, "Varita arcana", "weapon", "weapon", 0.8, Color(0.35, 0.62, 0.95), 1, 7.0, 1.0, 0.0, 55, 70, {}, 14.0, "arcane_focus", 0, 8.0)
		"staff":
			return ItemData.create(item_id, "Bastón arcano", "weapon", "weapon", 3.5, Color(0.48, 0.38, 0.75), 2, 11.0, 0.8, 0.0, 90, 110, {}, 17.0, "arcane_focus", 0, 12.0)
		"hatchet":
			return ItemData.create(item_id, "Hacha de mano", "weapon", "weapon", 1.8, Color(0.58, 0.38, 0.2), 1, 6.0, 1.1, 0.0, 65, 35, {}, 2.8)
		"shield_wood":
			return ItemData.create(item_id, "Escudo de madera", "shield", "weapon_1", 4.0, Color(0.45, 0.28, 0.12), 1, 0.0, 1.0, 5.0, 90, 50)
		"helmet_iron":
			return ItemData.create(item_id, "Casco de hierro", "armor", "head", 3.0, Color(0.45, 0.5, 0.58), 1, 0.0, 1.0, 3.0, 70, 55)
		"armor_leather":
			return ItemData.create(item_id, "Armadura de cuero", "armor", "body", 8.0, Color(0.45, 0.22, 0.1), 1, 0.0, 1.0, 8.0, 100, 75)
		"bandage":
			return ItemData.create(item_id, "Venda", "bandage", "inventory", 0.2, Color(0.9, 0.8, 0.65), 1, 0.0, 1.0, 0.0, 0, 8, {"heal": 40.0, "use_time": 2.0})
		"potion_strength":
			return ItemData.create(item_id, "Poción de fuerza", "potion", "inventory", 0.4, Color(0.75, 0.15, 0.2), 1, 0.0, 1.0, 0.0, 0, 20, {"power": 8.0, "duration": 12.0})
		"potion_swiftness":
			return ItemData.create(item_id, "Poción de agilidad", "potion", "inventory", 0.4, Color(0.2, 0.65, 0.95), 1, 0.0, 1.0, 0.0, 0, 20, {"agility": 6.0, "duration": 12.0})
		"scroll_fire":
			return ItemData.create(item_id, "Pergamino de fuego", "scroll", "inventory", 0.3, Color(0.8, 0.25, 0.1), 1, 0.0, 1.0, 0.0, 0, 30, {"power": 12.0, "duration": 8.0})
		"ring_ruby":
			return ItemData.create(item_id, "Anillo rubí", "jewelry", "ring", 0.1, Color(0.8, 0.1, 0.15), 1, 0.0, 1.0, 0.0, 0, 40)
	return {}

static func get_item_ids() -> Array[String]:
	return [
		"short_sword",
		"greatsword",
		"longbow",
		"wand",
		"staff",
		"hatchet",
		"shield_wood",
		"helmet_iron",
		"armor_leather",
		"bandage",
		"potion_strength",
		"potion_swiftness",
		"scroll_fire",
		"ring_ruby",
	]

static func shop_stock() -> Array:
	return [
		create_item("potion_strength"), create_item("potion_swiftness"),
		create_item("bandage"), create_item("short_sword"),
		create_item("greatsword"), create_item("longbow"), create_item("wand"),
		create_item("staff"), create_item("shield_wood"), create_item("helmet_iron"),
		create_item("armor_leather"), create_item("scroll_fire"),
	]