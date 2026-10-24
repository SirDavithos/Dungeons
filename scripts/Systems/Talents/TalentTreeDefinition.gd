class_name TalentTreeDefinition
extends Resource

## Rama de talentos. Un `.tres` por rama bajo `res://resources/talents/trees/`.
## Añadir una rama nueva es crear este recurso, su talento raíz y sus nodos;
## no se toca ningún `match` ni la lista de `CharacterData`.

@export_enum("físico", "mágico") var archetype: String = "físico"
@export var id: String = ""
## Clave de `translations/ui.csv`; nunca el nombre visible directamente.
@export var name_key: String = ""
@export var description_key: String = ""

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.strip_edges().is_empty():
		errors.append("el id está vacío")
	if name_key.strip_edges().is_empty():
		errors.append("name_key está vacío")
	if description_key.strip_edges().is_empty():
		errors.append("description_key está vacío")
	if not archetype in ["físico", "mágico"]:
		errors.append("archetype debe ser 'físico' o 'mágico'")
	return errors
