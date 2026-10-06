extends Node

const MAX_SLOTS: int = 4
var pending_slot: int = -1
var characters: Array = []

func _ready() -> void:
	if characters.size() == 0:
		characters = [null, null, null, null]
		_seed_default_characters()

func _seed_default_characters() -> void:
	var presets: Array = [
		{
			"name": "Aelrin",
			"sex": "hombre",
			"race": "elfo",
			"archetype": "mágico",
			"talent_tree_id": "elemental",
			"face": 1,
			"skin_tone": 1,
			"hairstyle": 1,
			"hair_color": 1,
			"level": 1,
			"max_health": 90,
			"max_mana": 100,
			"max_energy": 110,
			"health": 90,
			"mana": 100,
			"energy": 110,
			"resistance": 10,
			"power": 14,
			"agility": 18,
			"loadout": {"weapon_1_1": "staff", "weapon_2_1": "short_sword"},
			"color": Color(0.18, 0.85, 0.4),
			"scale": Vector3(1.25, 1.25, 1.25),
		},
		{
			"name": "Darian",
			"sex": "hombre",
			"race": "humano",
			"archetype": "físico",
			"talent_tree_id": "caballero",
			"face": 1,
			"skin_tone": 2,
			"hairstyle": 2,
			"hair_color": 2,
			"level": 1,
			"max_health": 100,
			"max_mana": 80,
			"max_energy": 100,
			"health": 100,
			"mana": 80,
			"energy": 100,
			"resistance": 10,
			"power": 10,
			"agility": 12,
			"loadout": {"weapon_1_1": "longbow", "weapon_2_1": "greatsword"},
			"color": Color(0.2, 0.5, 1.0),
			"scale": Vector3(1.0, 1.0, 1.0),
		},
		{
			"name": "Torgrim",
			"sex": "hombre",
			"race": "enano",
			"archetype": "físico",
			"talent_tree_id": "caballero",
			"face": 1,
			"skin_tone": 3,
			"hairstyle": 3,
			"hair_color": 3,
			"level": 1,
			"max_health": 110,
			"max_mana": 0,
			"max_energy": 80,
			"health": 110,
			"mana": 0,
			"energy": 80,
			"resistance": 18,
			"power": 14,
			"agility": 4,
			"loadout": {"weapon_1_1": "hatchet", "weapon_1_2": "shield_wood", "weapon_2_1": "hatchet"},
			"color": Color(0.45, 0.28, 0.14),
			"scale": Vector3(0.8, 0.8, 0.8),
		},
	]

	for index in range(presets.size()):
		if get_character(index) == null:
			add_character(index, presets[index])

func get_character(slot_index: int):
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return null
	if characters.size() <= slot_index:
		return null
	return characters[slot_index]

func add_character(slot_index: int, data: Dictionary) -> void:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return
	while characters.size() < MAX_SLOTS:
		characters.append(null)
	characters[slot_index] = data

func delete_character(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return
	if characters.size() <= slot_index:
		return
	characters[slot_index] = null

func get_first_empty_slot() -> int:
	for index in range(MAX_SLOTS):
		if get_character(index) == null:
			return index
	return -1
