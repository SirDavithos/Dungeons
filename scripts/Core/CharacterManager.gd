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
			"face": 1,
			"skin_tone": 1,
			"hairstyle": 1,
			"hair_color": 1,
			"level": 1,
			"max_health": 110,
			"max_mana": 120,
			"max_energy": 120,
			"health": 110,
			"mana": 120,
			"energy": 120,
			"resistance": 10,
			"power": 14,
			"agility": 18,
			"color": Color(0.18, 0.85, 0.4),
			"scale": Vector3(1.25, 1.25, 1.25),
		},
		{
			"name": "Darian",
			"sex": "hombre",
			"race": "humano",
			"archetype": "físico",
			"face": 1,
			"skin_tone": 2,
			"hairstyle": 2,
			"hair_color": 2,
			"level": 1,
			"max_health": 125,
			"max_mana": 90,
			"max_energy": 100,
			"health": 125,
			"mana": 90,
			"energy": 100,
			"resistance": 14,
			"power": 12,
			"agility": 12,
			"color": Color(0.2, 0.5, 1.0),
			"scale": Vector3(1.0, 1.0, 1.0),
		},
		{
			"name": "Torgrim",
			"sex": "hombre",
			"race": "enano",
			"archetype": "físico",
			"face": 1,
			"skin_tone": 3,
			"hairstyle": 3,
			"hair_color": 3,
			"level": 1,
			"max_health": 140,
			"max_mana": 60,
			"max_energy": 90,
			"health": 140,
			"mana": 60,
			"energy": 90,
			"resistance": 18,
			"power": 15,
			"agility": 8,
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
