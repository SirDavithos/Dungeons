class_name DifficultyDefinition
extends Resource

## Perfil de dificultad presentado en el pergamino de campaña.
## `seal_count` define cuántos sellos se llenan (1 fácil ... 5 lunático).
## Los multiplicadores de balance se añadirán cuando exista el GameDirector.

@export var id: StringName
@export var name_key: String
@export_range(1, 5, 1) var seal_count: int = 1
