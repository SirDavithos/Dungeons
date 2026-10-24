class_name MissionDefinition
extends Resource

## Nivel concreto dentro de una campaña. El nombre visible sale de `name_key`
## (clave de `translations/ui.csv`) y la escena es el nivel que se carga.

@export var id: StringName
@export var name_key: String
@export var scene: PackedScene
