class_name TalentDefinition
extends Resource

## Nodo de un árbol de talentos. Contenido editable: un `.tres` por talento bajo
## `res://resources/talents/`. El catálogo los registra por `id`; no hay ningún
## `match` por nombre de talento en el código.
##
## Las claves de `bonuses` viven en `TalentCatalog.BONUS_KEYS`: las planas suman
## atributos y las `_pct` son porcentajes sobre el valor base.

## Claves admitidas de `bonuses`: las planas suman atributos y las `_pct` son
## porcentajes sobre el valor base. Se declaran aquí para que el recurso pueda
## validarse sin depender del catálogo.
const BONUS_KEYS: Array[String] = [
	"max_health", "max_mana", "max_energy",
	"resistance", "power", "agility",
	"melee_damage_pct", "ranged_damage_pct", "magic_damage_pct",
	"backstab_damage_pct", "move_speed_pct",
]

@export_group("Identidad")
@export var id: String = ""
## Clave de `translations/ui.csv`; nunca el nombre visible directamente.
@export var name_key: String = ""
@export var description_key: String = ""
## Rama a la que pertenece. Vacío = talento común, elegible desde cualquier rama.
@export var tree_id: String = ""

@export_group("Desbloqueo")
## Nivel 0 es la raíz de la rama (equipo inicial). La UI agrupa por este valor.
@export var tier: int = 1
@export var min_level: int = 1
## Ids de talentos que deben estar ya desbloqueados.
@export var requires: Array[String] = []

@export_group("Efecto")
## Solo la raíz de una rama entrega equipo inicial.
@export var starting_kit: StartingKit = null
@export var bonuses: Dictionary = {}
## Habilidades activas que este nodo concede al aprenderlo (vacío = ninguna).
## La existencia de los ids la valida TalentCatalog contra AbilityCatalog.
@export var granted_ability_ids: Array[String] = []

func is_root() -> bool:
	return tier == 0

func is_shared() -> bool:
	return tree_id.strip_edges().is_empty()

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.strip_edges().is_empty():
		errors.append("el id está vacío")
	if name_key.strip_edges().is_empty():
		errors.append("name_key está vacío (no habrá nombre localizado)")
	if description_key.strip_edges().is_empty():
		errors.append("description_key está vacío (no habrá descripción)")
	if tier < 0:
		errors.append("tier no puede ser negativo")
	if min_level < 1:
		errors.append("min_level debe ser al menos 1")
	if is_root():
		if is_shared():
			errors.append("una raíz debe declarar su tree_id")
		if starting_kit == null:
			errors.append("la raíz debe declarar starting_kit")
		if not requires.is_empty():
			errors.append("la raíz no puede tener requisitos")
	elif starting_kit != null:
		errors.append("solo la raíz puede entregar starting_kit")
	if is_shared() and not requires.is_empty():
		errors.append("un talento común no puede tener requisitos")
	for required_id in requires:
		if required_id.strip_edges().is_empty():
			errors.append("requires contiene un id vacío")
	for granted_id in granted_ability_ids:
		if granted_id.strip_edges().is_empty() or granted_id != granted_id.strip_edges():
			errors.append("granted_ability_ids no debe llevar ids vacíos ni con espacios extremos")
	for bonus_key in bonuses:
		if not str(bonus_key) in BONUS_KEYS:
			errors.append("bonuses usa la clave desconocida '%s'" % str(bonus_key))
		elif not typeof(bonuses[bonus_key]) in [TYPE_INT, TYPE_FLOAT]:
			errors.append("bonuses['%s'] no es numérico" % str(bonus_key))
	return errors
