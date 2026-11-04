class_name EnemyEquipmentProfile
extends Resource

## Qué lleva puesto un enemigo. Guarda definiciones de objeto, nunca instancias:
## el spawn crea `ItemInstance` nuevas, igual que hace un `StartingKit`.
##
## Las ranuras son las de `InventorySystem` para que el equipo se sume con
## `ActorCombatProfile.add_equipment()` sin código propio.

@export var weapon: ItemDefinition = null
@export var shield: ItemDefinition = null
@export var body: ItemDefinition = null
@export var head: ItemDefinition = null

## Ranura -> definición. Las ranuras vacías no aparecen.
func to_slot_definitions() -> Dictionary:
	var slots: Dictionary = {}
	if weapon != null:
		slots["weapon_1_1"] = weapon
	if shield != null:
		slots["weapon_1_2"] = shield
	if body != null:
		slots["body"] = body
	if head != null:
		slots["head"] = head
	return slots

func validate() -> Array[String]:
	var errors: Array[String] = []
	if weapon != null and weapon.item_type != ItemDefinition.TYPE_WEAPON:
		errors.append("weapon debe ser un arma")
	if shield != null and shield.item_type != ItemDefinition.TYPE_SHIELD:
		errors.append("shield debe ser un escudo")
	if body != null and (body.item_type != ItemDefinition.TYPE_ARMOR or body.slot_type != "body"):
		errors.append("body debe ser una armadura de cuerpo")
	if head != null and (head.item_type != ItemDefinition.TYPE_ARMOR or head.slot_type != "head"):
		errors.append("head debe ser una armadura de cabeza")
	return errors
