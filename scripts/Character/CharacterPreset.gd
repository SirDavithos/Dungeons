class_name CharacterPreset
extends Resource

## Plantilla de personaje de ejemplo. `CharacterManager` la convierte al mismo
## diccionario que usan las pantallas, pero el contenido vive en `.tres`.

@export_group("Identidad")
@export var id: String = ""
@export var display_name: String = ""
@export_enum("hombre", "mujer") var sex: String = "hombre"
@export_enum("humano", "elfo", "enano") var race: String = "humano"
@export_enum("físico", "mágico") var archetype: String = "físico"
@export var talent_tree_id: String = ""

@export_group("Apariencia")
@export var face: int = 1
@export var skin_tone: int = 1
@export var hairstyle: int = 1
@export var hair_color: int = 1
@export var visual_color: Color = Color.WHITE
@export var visual_scale: Vector3 = Vector3.ONE

@export_group("Estadísticas")
@export var level: int = 1
@export var max_health: int = 100
@export var max_mana: int = 80
@export var max_energy: int = 100
@export var health: int = 100
@export var mana: int = 80
@export var energy: int = 100
@export var resistance: int = 10
@export var power: int = 10
@export var agility: int = 10

@export_group("Equipo inicial")
## slot de equipo -> id de objeto.
@export var loadout: Dictionary = {}
@export var starting_kit: StartingKit = null

func to_character_dict() -> Dictionary:
	var kit_path := starting_kit.resource_path if starting_kit != null else StartingKit.DEFAULT_PATH
	return {
		"name": display_name,
		"sex": sex,
		"race": race,
		"archetype": archetype,
		"talent_tree_id": talent_tree_id,
		"face": face,
		"skin_tone": skin_tone,
		"hairstyle": hairstyle,
		"hair_color": hair_color,
		"level": level,
		"max_health": max_health,
		"max_mana": max_mana,
		"max_energy": max_energy,
		"health": health,
		"mana": mana,
		"energy": energy,
		"resistance": resistance,
		"power": power,
		"agility": agility,
		"loadout": loadout.duplicate(true),
		"starting_kit_path": kit_path,
		"color": visual_color,
		"scale": visual_scale,
	}

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.strip_edges().is_empty():
		errors.append("el id del preset está vacío")
	if display_name.strip_edges().is_empty():
		errors.append("display_name está vacío")
	for slot_name in loadout:
		var item_id := str(loadout[slot_name])
		if ItemCatalog.get_definition(item_id) == null:
			errors.append("loadout('%s') referencia '%s', que no existe en el catálogo" % [slot_name, item_id])
	if starting_kit == null:
		errors.append("starting_kit no está asignado")
	return errors
