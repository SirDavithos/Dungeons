class_name ActorCombatProfile
extends RefCounted

## Perfil defensivo de un actor para el resolver de daño. Se construye desde
## `CharacterData` y el equipo, o desde metas de enemigos. No guarda salud ni
## energía: eso es estado de partida.

var base_resistance: float = 0.0
var armor: float = 0.0
var resistances: Dictionary = {}
var protection: Dictionary = {}
var source_label: String = ""

## Suma la resistencia aplicable a un tipo. La armadura genérica solo entra si
## el tipo la usa; `protection` es la segunda capa, por tipo.
func get_resistance(damage_type_id: String, extra_keys: PackedStringArray = PackedStringArray()) -> float:
	var type := DamageTypeCatalog.get_effective_type(damage_type_id)
	var total := 0.0
	if type.uses_armor:
		total += base_resistance + armor
	total += float(resistances.get(damage_type_id, 0.0))
	for key in type.resistance_keys:
		total += float(resistances.get(str(key), 0.0))
	for key in extra_keys:
		total += float(resistances.get(str(key), 0.0))
	total += float(protection.get(damage_type_id, 0.0))
	return maxf(0.0, total)

func add_resistance(key: String, value: float) -> void:
	if key.is_empty():
		return
	resistances[key] = float(resistances.get(key, 0.0)) + value

func add_protection(key: String, value: float) -> void:
	if key.is_empty():
		return
	protection[key] = float(protection.get(key, 0.0)) + value

func add_equipment(equipped: Dictionary) -> void:
	var seen: Array[ItemInstance] = []
	for entry in equipped.values():
		var item := entry as ItemInstance
		if item == null or seen.has(item):
			continue
		seen.append(item)
		if item.get_item_type() not in [ItemDefinition.TYPE_ARMOR, ItemDefinition.TYPE_SHIELD]:
			continue
		armor += item.get_armor()
		var item_protection := item.get_protection()
		for key in item_protection:
			add_protection(str(key), float(item_protection[key]))

func duplicate_profile() -> ActorCombatProfile:
	var copy := ActorCombatProfile.new()
	copy.base_resistance = base_resistance
	copy.armor = armor
	copy.resistances = resistances.duplicate(true)
	copy.protection = protection.duplicate(true)
	copy.source_label = source_label
	return copy

func to_dictionary() -> Dictionary:
	return {
		"base_resistance": base_resistance,
		"armor": armor,
		"resistances": resistances.duplicate(true),
		"protection": protection.duplicate(true),
		"source": source_label,
	}

## Construye el perfil de un personaje (jugador o bot) desde sus datos y su
## equipo. Los datos de personaje pueden traer `resistances` adicionales.
static func from_character(character_data: Dictionary, equipped: Dictionary = {}) -> ActorCombatProfile:
	var profile := ActorCombatProfile.new()
	profile.base_resistance = maxf(0.0, float(character_data.get("resistance", 0.0)))
	var saved_resistances = character_data.get("resistances", {})
	if saved_resistances is Dictionary:
		profile.resistances = (saved_resistances as Dictionary).duplicate(true)
	profile.source_label = str(character_data.get("name", ""))
	profile.add_equipment(equipped)
	return profile

## Construye el perfil de un enemigo a partir de sus metas. No depende de
## `ItemDefinition`: los enemigos no llevan inventario.
static func from_actor_metas(actor: Node) -> ActorCombatProfile:
	var profile := ActorCombatProfile.new()
	if actor == null:
		return profile
	profile.base_resistance = maxf(0.0, float(actor.get_meta("resistance", 0.0)))
	profile.armor = maxf(0.0, float(actor.get_meta("armor", 0.0)))
	var resistances_value = actor.get_meta("resistances", {})
	if resistances_value is Dictionary:
		profile.resistances = (resistances_value as Dictionary).duplicate(true)
	var protection_value = actor.get_meta("protection", {})
	if protection_value is Dictionary:
		profile.protection = (protection_value as Dictionary).duplicate(true)
	profile.source_label = str(actor.get_meta("display_name", actor.name))
	return profile
