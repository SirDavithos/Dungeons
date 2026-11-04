class_name LevelEventDefinition
extends Resource

## Encuentro reutilizable de nivel. `crescendo` es finito: spawnea `waves`
## oleadas y se apaga. `gauntlet` no termina por sí solo, pero nunca supera
## `max_alive` enemigos vivos; se apaga con la salida del nivel.
## `shortcut: el gauntlet solo se detiene al ganar la misión; si hace falta un
## refugio/puerta, esa condición se añade aquí.

@export var id: String = ""
@export_enum("crescendo", "gauntlet") var event_type: String = "crescendo"
@export var enemy_ids: Array[StringName] = [&"goblin_melee"]
@export var wave_size: int = 3
## Solo `crescendo`: oleadas que spawnea antes de apagarse (mínimo 1).
@export var waves: int = 1
## Tope de enemigos vivos. Es el freno del gauntlet y de cualquier refuerzo.
@export var max_alive: int = 8
## Segundos entre oleadas (o entre refuerzos del gauntlet).
@export var spawn_interval: float = 2.0
