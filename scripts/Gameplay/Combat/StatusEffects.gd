class_name StatusEffects
extends RefCounted

const ON_FIRE_TICK_INTERVAL: float = 1.0
const ON_FIRE_LINGER_DURATION: float = 4.0

var game: Node3D
var _active_statuses: Dictionary = {}

func setup(owner: Node3D) -> void:
	game = owner

func update_temporary_buffs(delta: float) -> void:
	var buff_time := float(game.get("temporary_buff_time"))
	if buff_time <= 0.0:
		return
	buff_time = maxf(0.0, buff_time - delta)
	game.set("temporary_buff_time", buff_time)
	if buff_time <= 0.0:
		game.set("temporary_power_bonus", 0.0)
		game.set("temporary_speed_bonus", 0.0)

func apply_on_fire(actor: CharacterBody3D, damage_per_tick: float, tick_interval: float, linger_duration: float) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if actor.get_meta("downed", false) or actor.get_meta("dead", false):
		return
	if actor.has_meta("alive") and not bool(actor.get_meta("alive", false)):
		return
	var status_key := actor.get_instance_id()
	var status: Dictionary = _active_statuses.get(status_key, {})
	if not bool(status.get("on_fire", false)):
		status["fire_timer"] = maxf(0.01, tick_interval)
	status["on_fire"] = true
	status["fire_damage"] = maxf(0.0, damage_per_tick)
	status["fire_interval"] = maxf(0.01, tick_interval)
	status["fire_linger"] = maxf(0.0, linger_duration)
	status["in_fire"] = true
	_active_statuses[status_key] = status
	actor.set_meta("on_fire", true)

## Ralentización o congelación por tiempo: factor de velocidad (0 = congelado)
## que leen jugador, aliados, enemigos y jefe al moverse. Refrescar toma el
## factor nuevo y el mayor tiempo restante.
func apply_slow(actor: CharacterBody3D, factor: float, duration: float) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if actor.get_meta("downed", false) or actor.get_meta("dead", false):
		return
	if actor.has_meta("alive") and not bool(actor.get_meta("alive", false)):
		return
	if duration <= 0.0:
		return
	var status_key := actor.get_instance_id()
	var status: Dictionary = _active_statuses.get(status_key, {})
	var clamped := clampf(factor, 0.0, 1.0)
	status["slow_factor"] = clamped
	status["slow_timer"] = maxf(float(status.get("slow_timer", 0.0)), duration)
	_active_statuses[status_key] = status
	actor.set_meta("slow_factor", clamped)
	actor.set_meta("slow_timer", status["slow_timer"])

## Los estados se simulan desde un único punto para que también avancen los
## enemigos, que no pasan por `_update_actor_resources`.
func update_all(delta: float) -> void:
	for status_key in _active_statuses.keys():
		var actor := instance_from_id(status_key) as CharacterBody3D
		if actor == null or not is_instance_valid(actor):
			_active_statuses.erase(status_key)
			continue
		_update_status(actor, delta)

func _update_status(actor: CharacterBody3D, delta: float) -> void:
	var status_key := actor.get_instance_id()
	var status: Dictionary = _active_statuses.get(status_key, {})
	# El slow tickea con independencia del fuego; al expirar se limpia la meta.
	if float(status.get("slow_timer", 0.0)) > 0.0:
		status["slow_timer"] = float(status["slow_timer"]) - delta
		if float(status["slow_timer"]) <= 0.0:
			status.erase("slow_timer")
			status.erase("slow_factor")
			actor.set_meta("slow_factor", 1.0)
			actor.set_meta("slow_timer", 0.0)
		else:
			actor.set_meta("slow_timer", float(status["slow_timer"]))
	if not bool(status.get("on_fire", false)):
		if status.has("slow_factor"):
			_active_statuses[status_key] = status
		else:
			_active_statuses.erase(status_key)
		actor.set_meta("on_fire", false)
		return
	if actor.get_meta("downed", false) or actor.get_meta("dead", false):
		_active_statuses.erase(status_key)
		actor.set_meta("on_fire", false)
		actor.set_meta("slow_factor", 1.0)
		actor.set_meta("slow_timer", 0.0)
		return
	if actor.has_meta("alive") and not bool(actor.get_meta("alive", false)):
		_active_statuses.erase(status_key)
		actor.set_meta("on_fire", false)
		actor.set_meta("slow_factor", 1.0)
		actor.set_meta("slow_timer", 0.0)
		return
	if bool(status.get("in_fire", false)):
		status["fire_linger"] = float(status.get("fire_linger", ON_FIRE_LINGER_DURATION))
	else:
		status["fire_linger"] = maxf(0.0, float(status.get("fire_linger", 0.0)) - delta)
		if status["fire_linger"] <= 0.0:
			status["on_fire"] = false
			if status.has("slow_factor"):
				_active_statuses[status_key] = status
			else:
				_active_statuses.erase(status_key)
			actor.set_meta("on_fire", false)
			return
	status["in_fire"] = false
	status["fire_timer"] = float(status.get("fire_timer", ON_FIRE_TICK_INTERVAL)) - delta
	if status["fire_timer"] > 0.0:
		_active_statuses[status_key] = status
		return
	status["fire_timer"] = maxf(0.01, float(status.get("fire_interval", ON_FIRE_TICK_INTERVAL)))
	_active_statuses[status_key] = status
	var context := DamageContext.new()
	context.target = actor
	context.raw_damage = float(status.get("fire_damage", 8.0))
	context.damage_type_id = "fire"
	context.is_periodic = true
	var result := game.call("_apply_damage_context", context) as DamageResult
	game.call("_apply_damage_result", actor, result)
	# _apply_damage_result solo resta vida al enemigo; quien derrota es esta
	# ruta o el golpe que lo baja (mismo patrón que PlayerCombat/EnemyAttacks).
	if actor != game.get("player") and not bool(actor.get_meta("ally", false)) \
			and bool(actor.get_meta("alive", false)) \
			and float(actor.get_meta("health", 12.0)) <= 0.0:
		game.call("_kill_enemy", actor, false)
