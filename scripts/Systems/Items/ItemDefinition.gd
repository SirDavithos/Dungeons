class_name ItemDefinition
extends Resource

## Datos compartidos e inmutables de un objeto. Nunca guarda estado de partida:
## la durabilidad, la munición y la cantidad viven en `ItemInstance`.
##
## Un archivo `.tres` por objeto, bajo `res://resources/items/`. El `id` debe
## coincidir con la ruta lógica del catálogo (`weapon_sword_short`, ...).

const TYPE_WEAPON := "weapon"
const TYPE_SHIELD := "shield"
const TYPE_ARMOR := "armor"
const TYPE_BANDAGE := "bandage"
const TYPE_POTION := "potion"
const TYPE_SCROLL := "scroll"
const TYPE_JEWELRY := "jewelry"
## Foco de conjuros (libro sagrado, etc.): se equipa como arma pero no golpea.
## La habilidad que lo use se añadirá con el sistema de talentos activos.
const TYPE_FOCUS := "focus"
## Faltiquera de cinturón: no es consumible, contiene un consumible usable.
const TYPE_POUCH := "pouch"

const SLOT_INVENTORY := "inventory"

const POUCH_CATEGORY_NONE := "none"
const POUCH_CATEGORY_BANDAGE := "bandage"
const POUCH_CATEGORY_POTION_SCROLL := "potion_scroll"
const POUCH_CATEGORIES: Array[String] = [POUCH_CATEGORY_BANDAGE, POUCH_CATEGORY_POTION_SCROLL]

@export_group("Identidad")
@export var id: String = ""
## Clave de `translations/ui.csv`; nunca el nombre visible directamente.
@export var name_key: String = ""
@export_enum("weapon", "shield", "armor", "bandage", "potion", "scroll", "jewelry", "focus", "pouch") var item_type: String = TYPE_WEAPON
@export_enum("weapon", "weapon_1", "weapon_2", "head", "body", "arms", "boots", "belt", "necklace", "ring", "inventory") var slot_type: String = SLOT_INVENTORY
## Solo para faltiqueras: categoría de consumible que puede guardar.
@export_enum("none", "bandage", "potion_scroll") var pouch_category: String = POUCH_CATEGORY_NONE

@export_group("Físico")
@export var weight: float = 0.0
@export var occupied_slots: int = 1
@export var icon_color: Color = Color(0.5, 0.5, 0.5, 1.0)

@export_group("Combate")
@export var damage: float = 0.0
@export var attack_speed: float = 1.0
## Alcance en unidades de mundo. Cada arma melee declara el suyo en su `.tres`;
## `Game._perform_attack()` lo usa como radio del arco de golpe.
@export var attack_range: float = 2.8
@export_enum("melee", "bow", "arcane_focus") var attack_mode: String = "melee"
## Ángulo del arco del golpe melee, en grados. Solo lo usan las armas melee.
@export_range(10.0, 360.0, 5.0) var attack_arc: float = 90.0
## Número máximo de cuerpos que alcanza un golpe melee. 1 = un solo objetivo.
@export_range(1, 8, 1) var max_targets: int = 1
## Parámetros del empujón (bloqueo + ataque). Se pueden ajustar por arma;
## el alcance común inicial queda en 2.8 y los escudos amplían el arco.
@export_range(0.1, 20.0, 0.1) var push_range: float = 2.8
@export_range(10.0, 360.0, 5.0) var push_arc: float = 90.0
@export_range(0.1, 10.0, 0.1) var push_cooldown: float = 1.2
@export_range(0.1, 30.0, 0.1) var push_knockback: float = 6.0
@export_range(0.05, 5.0, 0.05) var push_stagger_duration: float = 0.55
## Velocidad del proyectil en unidades por segundo. Solo la usan las armas con
## `attack_mode` a distancia.
@export var projectile_speed: float = 22.0
@export var ammo_capacity: int = 0
@export var mana_cost: float = 0.0
@export var armor: float = 0.0
## Tipo de daño del arma. Debe existir en `resources/combat/damage_types/`.
@export var damage_type_id: String = ""
## Segunda capa de la matriz defensiva: modificador por tipo sobre la armadura
## genérica. Puede ser negativo para representar una debilidad (por ejemplo,
## placas frente a contundente). Solo las piezas de armadura y escudos lo usan.
@export var protection: Dictionary = {}
## Coste de energía de un golpe bloqueado con este escudo, como fracción del
## daño bruto. Sin escudo, `Game` usa un valor base más alto.
@export_range(0.05, 1.0, 0.05) var block_cost_factor: float = 0.8
@export var max_durability: int = 0

@export_group("Economía y efecto")
@export var price_gold: int = 0
@export var effect: ItemEffect = null

func get_display_name() -> String:
	if name_key.is_empty():
		return id
	return tr(name_key)

func is_equippable() -> bool:
	return slot_type != SLOT_INVENTORY

func is_weapon() -> bool:
	return item_type == TYPE_WEAPON or item_type == TYPE_SHIELD

func is_consumable() -> bool:
	return item_type in [TYPE_BANDAGE, TYPE_POTION, TYPE_SCROLL]

func is_pouch() -> bool:
	return item_type == TYPE_POUCH

## Comprueba la categoría declarada por la faltiquera. El contenido se valida
## al cargarlo; una faltiquera solo puede llevar un consumible a la vez.
func accepts_consumable(item: ItemInstance) -> bool:
	if not is_pouch() or item == null:
		return false
	var consumable_type := item.get_item_type()
	match pouch_category:
		POUCH_CATEGORY_BANDAGE:
			return consumable_type == TYPE_BANDAGE
		POUCH_CATEGORY_POTION_SCROLL:
			return consumable_type == TYPE_POTION or consumable_type == TYPE_SCROLL
	return false

func is_ranged() -> bool:
	return attack_mode in ["bow", "arcane_focus"]

func get_damage_type() -> String:
	return damage_type_id

func get_protection() -> Dictionary:
	return protection

func get_block_cost_factor() -> float:
	return block_cost_factor

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.strip_edges().is_empty():
		errors.append("el id está vacío")
	if name_key.strip_edges().is_empty():
		errors.append("name_key está vacío (no habrá nombre localizado)")
	if occupied_slots < 1:
		errors.append("occupied_slots debe ser al menos 1")
	if weight < 0.0:
		errors.append("weight no puede ser negativo")
	if price_gold < 0:
		errors.append("price_gold no puede ser negativo")
	if max_durability < 0:
		errors.append("max_durability no puede ser negativa")
	if ammo_capacity < 0:
		errors.append("ammo_capacity no puede ser negativa")
	if attack_speed <= 0.0:
		errors.append("attack_speed debe ser mayor que 0")
	if attack_range < 0.0:
		errors.append("attack_range no puede ser negativo")
	if push_range <= 0.0:
		errors.append("push_range debe ser mayor que 0")
	if push_arc < 10.0 or push_arc > 360.0:
		errors.append("push_arc debe estar entre 10 y 360")
	if push_cooldown <= 0.0:
		errors.append("push_cooldown debe ser mayor que 0")
	if push_knockback <= 0.0:
		errors.append("push_knockback debe ser mayor que 0")
	if push_stagger_duration <= 0.0:
		errors.append("push_stagger_duration debe ser mayor que 0")
	if mana_cost < 0.0:
		errors.append("mana_cost no puede ser negativo")
	if armor < 0.0:
		errors.append("armor no puede ser negativa")
	if block_cost_factor < 0.05 or block_cost_factor > 1.0:
		errors.append("block_cost_factor debe estar entre 0.05 y 1.0")
	if damage > 0.0 and item_type in [TYPE_WEAPON, TYPE_SHIELD] and damage_type_id.strip_edges().is_empty():
		errors.append("un arma con daño debe declarar damage_type_id")
	for key in protection:
		if str(key).strip_edges().is_empty():
			errors.append("protection no puede contener tipos vacíos")
		if typeof(protection[key]) not in [TYPE_INT, TYPE_FLOAT]:
			errors.append("protection['%s'] debe ser numérico" % str(key))
	if is_pouch():
		if slot_type != "belt":
			errors.append("una faltiquera debe usar slot_type 'belt'")
		if occupied_slots != 1:
			errors.append("una faltiquera debe ocupar exactamente un hueco")
		if not pouch_category in POUCH_CATEGORIES:
			errors.append("pouch_category debe ser 'bandage' o 'potion_scroll'")
	elif pouch_category != POUCH_CATEGORY_NONE:
		errors.append("solo las faltiqueras pueden declarar pouch_category")
	return errors
