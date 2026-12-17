class_name PartyLifecycle
extends RefCounted

const ALLY_REVIVE_TIME: float = 3.0
const ALLY_INTERACTION_RANGE: float = 2.2
const PARTY_MEMBER_REVIVE_HEALTH_RATIO: float = 0.35
const PARTY_MEMBER_MAX_FALLS: int = 3
# Un derribado pierde 240 puntos de sangrado a 2 por segundo: dos minutos antes
# de morir si nadie lo levanta. Los golpes que le llegan también lo consumen.
const PARTY_MEMBER_BLEED_HEALTH: float = 240.0
const PARTY_MEMBER_BLEED_PER_SECOND: float = 2.0
const VOID_FALL_THRESHOLD: float = -10.0

var game: Node3D
var default_move_speed: float = 5.5

func setup(owner: Node3D, fallback_move_speed: float) -> void:
	game = owner
	default_move_speed = fallback_move_speed

## `allied_bots` llega sin tipo por `get()`; se tipa para que el compilador
## pueda inferir las distancias de los bucles de rescate y sangrado.
func _bots() -> Array[CharacterBody3D]:
	var bots: Array[CharacterBody3D] = []
	var value = game.get("allied_bots")
	if value is Array:
		for item in value:
			if item is CharacterBody3D:
				bots.append(item)
	return bots

func revive_member(member: CharacterBody3D) -> void:
	if member == null or not is_instance_valid(member) or not member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	member.set_meta("downed", false)
	member.set_meta("critical", false)
	member.set_meta("alive", true)
	var player := game.get("player") as CharacterBody3D
	var restored_health := maxf(
		1.0,
		float(member.get_meta("max_health", float(game.get("player_max_health")) if member == player else 100.0)) * PARTY_MEMBER_REVIVE_HEALTH_RATIO
	)
	if member == player:
		game.set("player_health", restored_health)
		member.set_meta("health", restored_health)
	else:
		member.set_meta("health", restored_health)
	member.rotation.z = 0.0
	member.position.y = maxf(member.position.y, 0.9)
	member.velocity = Vector3.ZERO
	if member == player:
		game.set("player_blocking", false)
	var collider = member.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider != null:
		collider.set_deferred("disabled", false)
	var body_mesh = member.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh != null:
		body_mesh.visible = true
	game.call("_update_ally_health_bar", member)
	var status_label := game.get("status_label") as Label
	if status_label != null:
		status_label.text = tr("UI_ALLY_REVIVED") % member.get_meta("display_name", member.name)

func try_bot_rescue(rescuer: CharacterBody3D, delta: float) -> bool:
	if rescuer == null or not is_instance_valid(rescuer) or not rescuer.get_meta("alive", false):
		return false
	var player := game.get("player") as CharacterBody3D
	var allied_bots: Array[CharacterBody3D] = _bots()
	var rescue_target: CharacterBody3D
	if player != null and player.get_meta("downed", false) and not player.get_meta("dead", false):
		rescue_target = player
	else:
		var nearest_distance := INF
		for candidate in allied_bots:
			if candidate == null or not is_instance_valid(candidate) or candidate == rescuer:
				continue
			if not candidate.get_meta("downed", false) or candidate.get_meta("dead", false):
				continue
			var distance := rescuer.global_position.distance_to(candidate.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				rescue_target = candidate
	if rescue_target == null:
		rescuer.set_meta("rescue_progress", 0.0)
		return false

	var nearest_rescuer: CharacterBody3D
	var nearest_rescuer_distance := INF
	for candidate in allied_bots:
		if candidate == null or not is_instance_valid(candidate) or not candidate.get_meta("alive", false):
			continue
		var distance := candidate.global_position.distance_to(rescue_target.global_position)
		if distance < nearest_rescuer_distance:
			nearest_rescuer_distance = distance
			nearest_rescuer = candidate
	if nearest_rescuer != rescuer:
		rescuer.set_meta("rescue_progress", 0.0)
		return false

	var rescue_offset := rescue_target.global_position - rescuer.global_position
	rescue_offset.y = 0.0
	if rescue_offset.length() > ALLY_INTERACTION_RANGE:
		rescuer.set_meta("rescue_progress", 0.0)
		var direction := rescue_offset.normalized()
		rescuer.velocity.x = direction.x * float(rescuer.get_meta("move_speed", default_move_speed))
		rescuer.velocity.z = direction.z * float(rescuer.get_meta("move_speed", default_move_speed))
		rescuer.velocity.y -= 18.0 * delta
		if rescuer.is_on_floor() and rescuer.velocity.y < 0.0:
			rescuer.velocity.y = 0.0
		rescuer.look_at(rescue_target.global_position, Vector3.UP)
		rescuer.move_and_slide()
		return true

	rescuer.velocity = Vector3.ZERO
	rescuer.move_and_slide()
	var rescue_progress := float(rescuer.get_meta("rescue_progress", 0.0)) + delta
	rescuer.set_meta("rescue_progress", rescue_progress)
	game.call(
		"_set_action_progress",
		"UI_ACTION_REVIVING_ALLY",
		rescue_progress / ALLY_REVIVE_TIME,
		[str(rescue_target.get_meta("display_name", rescue_target.name))]
	)
	if rescue_progress >= ALLY_REVIVE_TIME:
		revive_member(rescue_target)
		rescuer.set_meta("rescue_progress", 0.0)
		game.call("_clear_action_progress")
	return true

func apply_damage(member: CharacterBody3D, damage: float) -> void:
	if member == null or not is_instance_valid(member) or member.get_meta("dead", false):
		return
	if member.get_meta("god_mode", false):
		return
	if member.get_meta("downed", false):
		# Un derribado sigue siendo golpeable; el daño le consume el sangrado.
		damage_downed(member, damage)
		return
	if damage > 0.0:
		interrupt_rescue(member)
	var player := game.get("player") as CharacterBody3D
	var is_controlled_player := member == player
	var health := float(game.get("player_health")) if is_controlled_player else float(member.get_meta("health", 100.0))
	health = maxf(0.0, health - damage)
	if is_controlled_player:
		game.set("player_health", health)
		member.set_meta("health", health)
	else:
		member.set_meta("health", health)
	if health <= 0.0:
		down_member(member)

func interrupt_rescue(rescuer: CharacterBody3D) -> void:
	var player := game.get("player") as CharacterBody3D
	if rescuer == player:
		var interaction_target = game.get("interaction_target") as Node3D
		if interaction_target != null and is_instance_valid(interaction_target) and interaction_target.get_meta("ally", false) and interaction_target.get_meta("downed", false):
			game.call("_cancel_held_interaction")
		return
	if not rescuer.has_meta("rescue_progress") or float(rescuer.get_meta("rescue_progress", 0.0)) <= 0.0:
		return
	rescuer.set_meta("rescue_progress", 0.0)
	game.call("_clear_action_progress")

func down_member(member: CharacterBody3D) -> void:
	var player := game.get("player") as CharacterBody3D
	var fall_count := int(member.get_meta("fall_count", 0)) + 1
	member.set_meta("fall_count", fall_count)
	member.velocity = Vector3.ZERO
	if member == player:
		game.set("player_health", 0.0)
		member.set_meta("health", 0.0)
		game.set("player_blocking", false)
		game.call("_reset_bandage_progress")
		game.call("_cancel_held_interaction")
	else:
		member.set_meta("health", 0.0)
	if fall_count >= PARTY_MEMBER_MAX_FALLS:
		kill_member(member)
		return

	member.set_meta("alive", false)
	member.set_meta("downed", true)
	member.set_meta("critical", fall_count == PARTY_MEMBER_MAX_FALLS - 1)
	member.set_meta("dead", false)
	member.set_meta("bleed_health", PARTY_MEMBER_BLEED_HEALTH)
	member.set_meta("blocking", false)
	member.rotation.z = PI * 0.5
	member.position.y = maxf(member.position.y, 0.9)
	var collider = member.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider != null and member != player:
		collider.set_deferred("disabled", true)
	var status_label := game.get("status_label") as Label
	if status_label != null:
		status_label.text = tr("UI_ALLY_DOWNED_HOLD_INTERACT") % str(member.get_meta("display_name", member.name))
	game.call("_update_ally_health_bar", member)
	if bool(game.call("_simulates_enemies")) and is_wiped():
		var flow = game.get("mission_flow")
		if flow != null:
			flow.call("end_mission_in_defeat")

## Muerte definitiva: la usan la tercera caída y el sangrado agotado.
func kill_member(member: CharacterBody3D) -> void:
	if member == null or not is_instance_valid(member):
		return
	var enemy_system = game.get("enemy_system")
	var pouncer: CharacterBody3D = (member.get_meta("pounced_by") as CharacterBody3D) if member.has_meta("pounced_by") else null
	if pouncer != null and is_instance_valid(pouncer) and enemy_system != null:
		enemy_system.call("interrupt_pounce", pouncer)
	var player := game.get("player") as CharacterBody3D
	if member == player:
		var camera = game.get("game_camera")
		if camera != null:
			camera.call("start_death_camera", member.position)
	member.set_meta("downed", false)
	member.set_meta("critical", false)
	member.set_meta("alive", false)
	member.set_meta("dead", true)
	member.visible = false
	member.position.y = -100.0
	var collider = member.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider != null:
		collider.set_deferred("disabled", true)
	if bool(game.call("_simulates_enemies")) and is_wiped():
		var flow = game.get("mission_flow")
		if flow != null:
			flow.call("end_mission_in_defeat")

## El sangrado lleva su propia cuenta porque `health` está a 0 en el suelo.
func update_bleed(delta: float) -> void:
	for member in downed_members():
		damage_downed(member, PARTY_MEMBER_BLEED_PER_SECOND * delta)

func downed_members() -> Array[CharacterBody3D]:
	var members: Array[CharacterBody3D] = []
	var player := game.get("player") as CharacterBody3D
	if player != null and is_instance_valid(player) and player.get_meta("downed", false) and not player.get_meta("dead", false):
		members.append(player)
	var allied_bots: Array[CharacterBody3D] = _bots()
	for ally in allied_bots:
		if ally != null and is_instance_valid(ally) and ally.get_meta("downed", false) and not ally.get_meta("dead", false):
			members.append(ally)
	return members

func damage_downed(member: CharacterBody3D, damage: float) -> void:
	var bleed := maxf(0.0, float(member.get_meta("bleed_health", PARTY_MEMBER_BLEED_HEALTH)) - maxf(0.0, damage))
	member.set_meta("bleed_health", bleed)
	game.call("_update_ally_health_bar", member)
	if bleed <= 0.0:
		kill_member(member)

## Solo un jugador humano puede cerrar la misión: los bots no llegan al
## objetivo. La derrota llega cuando ningún humano sigue en pie y ninguno de los
## caídos puede ser reanimado por un aliado vivo, aunque queden bots sanos.
func is_wiped() -> bool:
	var player := game.get("player") as CharacterBody3D
	var allied_bots: Array[CharacterBody3D] = _bots()
	var downed_human := false
	if player != null and is_instance_valid(player):
		if not player.get_meta("dead", false):
			if not player.get_meta("downed", false):
				return false
			downed_human = true
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally) or not ally.get_meta("network_player", false):
			continue
		if ally.get_meta("dead", false):
			continue
		if not ally.get_meta("downed", false):
			return false
		downed_human = true
	if not downed_human:
		return true
	for ally in allied_bots:
		if ally != null and is_instance_valid(ally):
			if ally.get_meta("alive", false) and not ally.get_meta("downed", false) and not ally.get_meta("dead", false):
				return false
	return true

func apply_heal(member: CharacterBody3D, amount: float) -> void:
	if member == null or not is_instance_valid(member) or amount <= 0.0:
		return
	if member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	var player := game.get("player") as CharacterBody3D
	if member == player:
		var healed := minf(float(game.get("player_max_health")), float(game.get("player_health")) + amount)
		game.set("player_health", healed)
		member.set_meta("health", healed)
	else:
		member.set_meta("health", minf(
			float(member.get_meta("max_health", 100.0)),
			float(member.get_meta("health", 0.0)) + amount
		))
	game.call("_update_ally_health_bar", member)

func update_safe_positions() -> void:
	var player := game.get("player") as CharacterBody3D
	if player != null and is_instance_valid(player):
		update_member_safe_position(player)
	for ally in _bots():
		update_member_safe_position(ally)

func update_member_safe_position(member: CharacterBody3D) -> void:
	if member == null or not is_instance_valid(member):
		return
	if not member.get_meta("alive", false) or member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	if member.global_position.y < VOID_FALL_THRESHOLD or not member.is_on_floor():
		return
	member.set_meta("last_safe_position", member.global_position)

func handle_void_fall(member: CharacterBody3D) -> void:
	if member == null or not is_instance_valid(member):
		return
	if member.get_meta("noclip", false):
		return
	if not member.get_meta("alive", false) or member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	if member.global_position.y >= VOID_FALL_THRESHOLD:
		return

	var safe_position: Vector3 = member.get_meta("last_safe_position", member.global_position)
	member.global_position = safe_position
	member.velocity = Vector3.ZERO
	# En red, el cliente recoloca su cuerpo pero no se autoderriba: el estado lo
	# decide el anfitrión y llega por _sync_party_state. El `.rpc_id` sale de Game.
	var player := game.get("player") as CharacterBody3D
	if member == player and bool(game.call("_is_network_game")) and not bool(game.call("_is_network_server")):
		game.call("_rpc_party_fall")
		return
	down_member(member)
