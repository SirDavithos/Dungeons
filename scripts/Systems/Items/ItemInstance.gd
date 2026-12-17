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
## Contenido de una faltiquera. Solo puede ser un consumible usable y se
## serializa de forma anidada con la instancia de la faltiquera.
var contained_item: ItemInstance = null

func get_definition() -> ItemDefinition:
	return definition

func get_display_name() -> String:
	return definition.get_display_name() if definition != null else tr("UI_ITEM_UNKNOWN")

func get_icon_color() -> Color:
	return definition.icon_color if definition != null else Color(0.45, 0.45, 0.5, 1.0)

func get_item_type() -> String:
	return definition.item_type if definition != null else ""

func is_consumable() -> bool:
	return definition != null and definition.is_consumable()

func get_slot_type() -> String:
	return definition.slot_type if definition != null else ItemDefinition.SLOT_INVENTORY

func is_pouch() -> bool:
	return definition != null and definition.is_pouch()

func can_store_consumable(item: ItemInstance) -> bool:
	if not is_pouch() or item == null or contained_item != null:
		return false
	return definition.accepts_consumable(item)

func store_consumable(item: ItemInstance) -> bool:
	if not can_store_consumable(item):
		return false
	contained_item = item
	return true

func take_consumable() -> ItemInstance:
	var item := contained_item
	contained_item = null
	return item

func get_weight() -> float:
	if definition == null:
		return 0.0
	var total := definition.weight * float(maxi(1, quantity))
	if contained_item != null:
		total += contained_item.get_weight()
	return total

func get_occupied_slots() -> int:
	return definition.occupied_slots if definition != null else 1

func get_damage_type_id() -> String:
	if definition == null or is_broken():
		return ""
	return definition.damage_type_id

func get_protection() -> Dictionary:
	if definition == null or is_broken():
		return {}
	return definition.protection

func get_block_cost_factor() -> float:
	if definition == null or is_broken():
		return 1.0
	return definition.block_cost_factor

func get_attack_mode() -> String:
	return definition.attack_mode if definition != null else "melee"

func get_attack_speed() -> float:
	return definition.attack_speed if definition != null else 1.0

func get_attack_range() -> float:
	return definition.attack_range if definition != null else 2.8

func get_attack_arc() -> float:
	return definition.attack_arc if definition != null else 90.0

func get_push_range() -> float:
	return definition.push_range if definition != null else 2.8

func get_push_arc() -> float:
	return definition.push_arc if definition != null else 90.0

func get_push_cooldown() -> float:
	return definition.push_cooldown if definition != null else 1.2

func get_push_knockback() -> float:
	return definition.push_knockback if definition != null else 6.0

func get_push_stagger_duration() -> float:
	return definition.push_stagger_duration if definition != null else 0.55

func get_max_targets() -> int:
	return definition.max_targets if definition != null else 1

func get_projectile_speed() -> float:
	return definition.projectile_speed if definition != null else 22.0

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

## Al romperse, la instancia se destruye (InventorySystem.destroy_broken_items);
## el objeto roto nunca persiste ni aporta daño o armadura.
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
	copy.contained_item = contained_item.duplicate_instance() if contained_item != null else null
	return copy

func to_save_dict() -> Dictionary:
	var save_data := {
		"definition_id": definition_id,
		"durability": durability,
		"ammo": ammo,
		"quantity": quantity,
	}
	if contained_item != null:
		save_data["contained_item"] = contained_item.to_save_dict()
	return save_data
