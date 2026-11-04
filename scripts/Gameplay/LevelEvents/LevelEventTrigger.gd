class_name LevelEventTrigger
extends Node3D

## Coloca este nodo en la escena para lanzar un encuentro: `auto_start` lo
## arranca al entrar al nivel y, si no, al acercarse el jugador a
## `trigger_radius`. Es de un solo uso, así que volver a pasar no respawnea.

@export var definition: LevelEventDefinition
@export var auto_start: bool = false
@export var trigger_radius: float = 6.0

var _started: bool = false


func _physics_process(_delta: float) -> void:
	if _started or definition == null:
		return
	var game := get_parent()
	if game == null or not bool(game.call("_simulates_enemies")):
		return
	var player := game.get("player") as CharacterBody3D
	if player == null or not is_instance_valid(player):
		return
	if auto_start or player.global_position.distance_to(global_position) <= trigger_radius:
		if bool(game.call("start_level_event", definition)):
			_started = true
