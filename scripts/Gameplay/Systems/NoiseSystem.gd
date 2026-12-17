class_name NoiseSystem
extends RefCounted

## Ruido emitido durante el tick actual. Las fuentes (pasos, ataques, puertas,
## hechizos) emiten eventos con su radio; los sentidos deciden quién los oye.
## `consume()` vacía la cola, así que solo se emite donde se simulan enemigos.

# Pesos provisionales: parado 1,5 m; andando `3.0 + peso × 0.4`.
const NOISE_EMIT_INTERVAL: float = 0.25
const MOVE_NOISE_BASE: float = 3.0
const MOVE_NOISE_PER_WEIGHT: float = 0.4
const IDLE_NOISE_RADIUS: float = 1.5

var _events: Array = []
var _emit_timer: float = 0.0

func emit(position: Vector3, radius: float, source: Node = null) -> void:
	if radius <= 0.0:
		return
	_events.append({"position": position, "radius": radius, "source": source})

func consume() -> Array:
	var events := _events
	_events = []
	return events

func clear() -> void:
	_events.clear()

## Emisión periódica del ruido de pasos de la party local (jugador y bots
## simulados). Las réplicas y jugadores remotos no emiten: su cuerpo no se simula.
func emit_party_noise(game: Node3D, delta: float) -> void:
	_emit_timer -= delta
	if _emit_timer > 0.0:
		return
	_emit_timer = NOISE_EMIT_INTERVAL
	var player := game.get("player") as CharacterBody3D
	emit_actor_noise(game, player)
	var allied_bots: Array[CharacterBody3D] = game.get("allied_bots")
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally):
			continue
		if ally.get_meta("network_player", false) or ally.get_meta("bot_replica", false):
			continue
		emit_actor_noise(game, ally)

func emit_actor_noise(game: Node3D, actor: CharacterBody3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	var moving := Vector2(actor.velocity.x, actor.velocity.z).length() > 0.5
	var radius := IDLE_NOISE_RADIUS
	if moving:
		radius = MOVE_NOISE_BASE + actor_armor_weight(game, actor) * MOVE_NOISE_PER_WEIGHT
	emit(actor.global_position, radius, actor)

func actor_armor_weight(game: Node3D, actor: CharacterBody3D) -> float:
	var equipment = game.get("equipment")
	var player := game.get("player") as CharacterBody3D
	var equipped: Dictionary = equipment.call("get_bot_equipped_dict", actor) if actor != player else equipment.call("get_player_equipped_dict")
	var total := 0.0
	for item in equipped.values():
		if item is ItemInstance and item.get_item_type() == ItemDefinition.TYPE_ARMOR:
			total += item.get_weight()
	return total
