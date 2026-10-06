class_name ItemData
extends RefCounted

static func create(item_id: String, item_name: String, item_type: String, slot_type: String, weight: float, icon_color: Color, occupied_slots: int = 1, damage: float = 0.0, attack_speed: float = 1.0, armor: float = 0.0, durability: int = 0, cost: int = 0, effects: Dictionary = {}, attack_range: float = 2.8, attack_mode: String = "melee", ammo: int = 0, mana_cost: float = 0.0) -> Dictionary:
	return {
		"id": item_id,
		"name": item_name,
		"type": item_type,
		"slot_type": slot_type,
		"weight": weight,
		"occupied_slots": occupied_slots,
		"damage": damage,
		"attack_speed": attack_speed,
		"attack_range": attack_range,
		"attack_mode": attack_mode,
		"ammo": ammo,
		"max_ammo": ammo,
		"mana_cost": mana_cost,
		"armor": armor,
		"durability": durability,
		"max_durability": durability,
		"cost": cost,
		"effects": effects,
		"icon_color": icon_color,
	}
