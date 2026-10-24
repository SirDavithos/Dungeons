class_name ItemInstance
extends Resource

## Estado mutable de un objeto concreto: referencia una definición común
## (`ItemDefinition`) y guarda lo que cambia durante la partida.

@export var definition_id: String = ""
@export var durability: int = 0
@export var ammo: int = 0
@export var quantity: int = 1

## La asigna `ItemCatalog` al crear la instancia; no se serializa en los .tres.
var definition: ItemDefinition = null

func get_definition() -> ItemDefinition:
	return definition

func get_display_name() -> String:
	return definition.get_display_name() if definition != null else tr("UI_ITEM_UNKNOWN")

func get_icon_color() -> Color:
	return definition.icon_color if definition != null else Color(0.45, 0.45, 0.5, 1.0)

func get_item_type() -> String:
	return definition.item_type if definition != null else ""

func get_slot_type() -> String:
	return definition.slot_type if definition != null else ItemDefinition.SLOT_INVENTORY

func get_weight() -> float:
	if definition == null:
		return 0.0
	return definition.weight * float(maxi(1, quantity))

func get_occupied_slots() -> int:
	return definition.occupied_slots if definition != null else 1

func get_attack_mode() -> String:
	return definition.attack_mode if definition != null else "melee"

func get_attack_speed() -> float:
	return definition.attack_speed if definition != null else 1.0

func get_attack_range() -> float:
	return definition.attack_range if definition != null else 2.8

func get_mana_cost() -> float:
	return definition.mana_cost if definition != null else 0.0

func get_max_ammo() -> int:
	return definition.ammo_capacity if definition != null else 0

func get_max_durability() -> int:
	return definition.max_durability if definition != null else 0

func get_effect() -> ItemEffect:
	return definition.effect if definition != null else null

func is_broken() -> bool:
	return get_max_durability() > 0 and durability <= 0

## Un objeto roto sigue existiendo (y conservando su desgaste) pero deja de
## aportar daño o armadura, como hacía el catálogo anterior.
func get_damage() -> float:
	return 0.0 if is_broken() or definition == null else definition.damage

func get_armor() -> float:
	return 0.0 if is_broken() or definition == null else definition.armor

func degrade() -> void:
	if get_max_durability() <= 0 or durability <= 0:
		return
	durability = maxi(0, durability - 1)

func has_ammo() -> bool:
	return ammo > 0

func consume_ammo() -> bool:
	if ammo <= 0:
		return false
	ammo -= 1
	return true

func duplicate_instance() -> ItemInstance:
	var copy := ItemInstance.new()
	copy.definition = definition
	copy.definition_id = definition_id
	copy.durability = durability
	copy.ammo = ammo
	copy.quantity = quantity
	return copy

func to_save_dict() -> Dictionary:
	return {
		"definition_id": definition_id,
		"durability": durability,
		"ammo": ammo,
		"quantity": quantity,
	}
