class_name PartySync
extends RefCounted

const PartyActorScene = preload("res://scenes/Gameplay/Actors/PartyActor.tscn")
const SNAPSHOT_BATCH_RESET_THRESHOLD: int = 1000

var game: Node3D

func setup(owner: Node3D) -> void:
	game = owner

func member_uid(member: CharacterBody3D) -> String:
	if member == null or not is_instance_valid(member):
		return ""
	var player := game.get("player") as CharacterBody3D
	if member == player:
		var api := game.call("_network_api") as MultiplayerAPI
		var local_id := api.get_unique_id() if api != null else 1
		return "peer:%d" % local_id
	if member.get_meta("network_player", false):
		return "peer:%d" % int(member.get_meta("peer_id", -1))
	var party_slot := int(member.get_meta("party_slot", -1))
	if party_slot < 0:
		return ""
	return "bot:%d" % party_slot

func state_flags(member: CharacterBody3D) -> int:
	var flags := 0
	if member.get_meta("downed", false):
		flags |= 1
	if member.get_meta("critical", false):
		flags |= 2
	if member.get_meta("dead", false):
		flags |= 4
	if member.get_meta("pounced", false):
		flags |= 8
	return flags

func local_player_display_name() -> String:
	var room_manager = game.get_node_or_null("/root/RoomManager")
	if room_manager != null:
		# El nombre del roster es el que ven los demás peers: usarlo también en
		# local evita que la etiqueta cambie según quién pregunte.
		var api := game.call("_network_api") as MultiplayerAPI
		var local_id := api.get_unique_id() if api != null else 1
		for player_info in room_manager.room_players:
			if int(player_info.get("peer_id", -1)) != local_id:
				continue
			var roster_name := str(player_info.get("name", "")).strip_edges()
			if not roster_name.is_empty():
				return roster_name
		if room_manager.has_method("get_local_player_name"):
			var room_name := str(room_manager.call("get_local_player_name")).strip_edges()
			if not room_name.is_empty():
				return room_name
	var character_data: Dictionary = game.call("_get_selected_character_data")
	var character_name := str(character_data.get("name", "")).strip_edges()
	if not character_name.is_empty():
		return character_name
	return tr("UI_PLAYER")

func bot_display_name(bot_data: Dictionary, party_slot: int) -> String:
	var bot_name := str(bot_data.get("name", "")).strip_edges()
	if not bot_name.is_empty():
		return bot_name
	return tr("UI_BOT_OPTION") % party_slot

func state_entry(member: CharacterBody3D) -> Array:
	var uid := member_uid(member)
	if uid.is_empty():
		return []
	var player := game.get("player") as CharacterBody3D
	var is_local_player := member == player
	var member_position := member.global_position
	var max_health := float(game.get("player_max_health")) if is_local_player else float(member.get_meta("max_health", 100.0))
	var health := float(game.get("player_health")) if is_local_player else float(member.get_meta("health", max_health))
	var max_mana := float(game.get("player_max_mana")) if is_local_player else float(member.get_meta("max_mana", 0.0))
	var mana := float(game.get("player_mana")) if is_local_player else float(member.get_meta("mana", max_mana))
	var max_energy := float(game.get("player_max_energy")) if is_local_player else float(member.get_meta("max_energy", 100.0))
	var energy := float(game.get("player_energy")) if is_local_player else float(member.get_meta("energy", max_energy))
	var body_color: Color = member.get_meta("body_color", Color(0.2, 0.7, 1.0))
	return [
		uid,
		str(member.get_meta("display_name", "")),
		max_health,
		health,
		int(member.get_meta("fall_count", 0)),
		state_flags(member),
		member_position.x,
		member_position.y,
		member_position.z,
		member.rotation.y,
		body_color,
		max_mana,
		mana,
		max_energy,
		energy,
		bool(member.get_meta("guard_broken", bool(game.get("player_guard_broken")) if is_local_player else false)),
		bool(member.get_meta("blocking", bool(game.get("player_blocking")) if is_local_player else false)),
		float(member.get_meta("parry_timer", float(game.get("player_parry_timer")) if is_local_player else 0.0)),
		float(member.get_meta("temporary_power_bonus", float(game.get("temporary_power_bonus")) if is_local_player else 0.0)),
		float(member.get_meta("temporary_speed_bonus", float(game.get("temporary_speed_bonus")) if is_local_player else 0.0)),
		float(member.get_meta("temporary_buff_time", float(game.get("temporary_buff_time")) if is_local_player else 0.0)),
	]

func send_party_state() -> void:
	var entries: Array = []
	var player := game.get("player") as CharacterBody3D
	if player != null and player.is_inside_tree():
		entries.append(state_entry(player))
	var allied_bots: Array[CharacterBody3D] = game.get("allied_bots")
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally) or not ally.is_inside_tree():
			continue
		var entry := state_entry(ally)
		if entry.is_empty():
			continue
		entries.append(entry)
	var enemy_sync_module = game.get("enemy_sync")
	var chunks: Array = enemy_sync_module.call("split_snapshot_entries", entries)
	var batch := int(game.get("network_party_batch")) + 1
	game.set("network_party_batch", batch)
	var chunk_count := chunks.size()
	for chunk_index in range(chunk_count):
		game.call("_rpc_party_state_chunk", batch, chunk_index, chunk_count, chunks[chunk_index])

func receive_party_chunk(batch_id: int, chunk_index: int, chunk_count: int, entries: Array) -> void:
	var received := int(game.get("network_party_batch_received"))
	if batch_id < received:
		# Mismo criterio que en los enemigos: un lote muy anterior solo se
		# acepta si el contador del anfitrión se reinició por cambio de escena.
		if (received - batch_id) < SNAPSHOT_BATCH_RESET_THRESHOLD:
			return
	var chunks_seen: Dictionary = game.get("network_party_chunks")
	var seen: Dictionary = game.get("network_party_seen")
	if batch_id != received:
		game.set("network_party_batch_received", batch_id)
		chunks_seen.clear()
		seen.clear()
	chunks_seen[chunk_index] = true
	for entry in entries:
		apply_state_entry(entry)
	if chunks_seen.size() < chunk_count:
		# Lote incompleto: se aplica lo recibido, pero no se elimina ninguna
		# réplica (podría venir en el trozo perdido).
		return
	prune_missing_replicas()
	chunks_seen.clear()
	seen.clear()

func apply_state_entry(entry: Variant) -> void:
	if typeof(entry) != TYPE_ARRAY:
		return
	var values := entry as Array
	if values.size() < 10:
		return
	var uid := str(values[0])
	if uid.is_empty():
		return
	var api := game.call("_network_api") as MultiplayerAPI
	if api == null:
		return
	var display_name := str(values[1])
	var max_health := float(values[2])
	var health := float(values[3])
	var fall_count := int(values[4])
	var flags := int(values[5])
	var target_position := Vector3(float(values[6]), float(values[7]), float(values[8]))
	var yaw := float(values[9])
	var body_color := Color(0.2, 0.7, 1.0)
	if values.size() > 10 and typeof(values[10]) == TYPE_COLOR:
		body_color = values[10]
	var max_mana := float(values[11]) if values.size() > 11 else 0.0
	var mana := float(values[12]) if values.size() > 12 else max_mana
	var max_energy := float(values[13]) if values.size() > 13 else 100.0
	var energy := float(values[14]) if values.size() > 14 else max_energy
	var guard_broken := bool(values[15]) if values.size() > 15 else false
	var blocking := bool(values[16]) if values.size() > 16 else false
	var parry_timer := float(values[17]) if values.size() > 17 else 0.0
	var power_bonus := float(values[18]) if values.size() > 18 else 0.0
	var speed_bonus := float(values[19]) if values.size() > 19 else 0.0
	var buff_time := float(values[20]) if values.size() > 20 else 0.0

	var is_local_player := uid == "peer:%d" % api.get_unique_id()
	var player := game.get("player") as CharacterBody3D
	var actor: CharacterBody3D
	if is_local_player:
		actor = player
	elif uid.begins_with("bot:"):
		actor = ensure_bot_replica(int(uid.substr(4)), display_name, body_color)
	else:
		var remote_players: Dictionary = game.get("remote_players")
		actor = remote_players.get(int(uid.substr(5))) as CharacterBody3D
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	actor.set_meta("max_mana", max_mana)
	actor.set_meta("mana", clampf(mana, 0.0, max_mana))
	actor.set_meta("max_energy", max_energy)
	actor.set_meta("energy", clampf(energy, 0.0, max_energy))
	actor.set_meta("guard_broken", guard_broken)
	actor.set_meta("blocking", blocking and not guard_broken)
	actor.set_meta("parry_timer", maxf(0.0, parry_timer))
	actor.set_meta("temporary_power_bonus", power_bonus)
	actor.set_meta("temporary_speed_bonus", speed_bonus)
	actor.set_meta("temporary_buff_time", maxf(0.0, buff_time))
	if is_local_player:
		game.set("player_max_mana", max_mana)
		game.set("player_mana", clampf(mana, 0.0, max_mana))
		game.set("player_max_energy", max_energy)
		game.set("player_energy", clampf(energy, 0.0, max_energy))
		game.set("player_guard_broken", guard_broken)
		game.set("player_blocking", blocking and not guard_broken)
		game.set("player_parry_timer", maxf(0.0, parry_timer))
		game.set("temporary_power_bonus", power_bonus)
		game.set("temporary_speed_bonus", speed_bonus)
		game.set("temporary_buff_time", maxf(0.0, buff_time))
	var seen: Dictionary = game.get("network_party_seen")
	seen[uid] = true
	if not display_name.is_empty():
		actor.set_meta("display_name", display_name)
	apply_member_state(actor, health, max_health, fall_count, flags)
	# La posición del jugador propio la manda este cliente y la de los demás
	# jugadores llega por _broadcast_player_transform. Solo los bots necesitan
	# que el anfitrión les dicte dónde están.
	if is_local_player or actor.get_meta("network_player", false):
		return
	var is_new_replica: bool = not bool(actor.get_meta("replica_placed", false))
	if is_new_replica or actor.get_meta("dead", false):
		actor.global_position = target_position
		actor.set_meta("replica_placed", true)
	else:
		actor.global_position = actor.global_position.lerp(target_position, 0.35)
	actor.rotation.y = yaw

func ensure_bot_replica(bot_slot: int, display_name: String, body_color: Color) -> CharacterBody3D:
	var bot_replicas: Dictionary = game.get("bot_replicas")
	var existing := bot_replicas.get(bot_slot) as CharacterBody3D
	if existing != null and is_instance_valid(existing) and existing.is_inside_tree():
		return existing
	var replica := PartyActorScene.instantiate() as CharacterBody3D
	replica.name = "NetworkBot_%d" % bot_slot
	var player := game.get("player") as CharacterBody3D
	var spawn_origin := player.global_position if player != null else Vector3.ZERO
	var party_spawn = game.get("party_spawn")
	replica.position = spawn_origin + party_spawn.call("spawn_offset", bot_slot)
	replica.set_meta("alive", true)
	replica.set_meta("ally", true)
	replica.set_meta("bot_replica", true)
	replica.set_meta("party_slot", bot_slot)
	replica.set_meta("bot_slot", -1)
	replica.set_meta("display_name", display_name)
	replica.set_meta("downed", false)
	replica.set_meta("critical", false)
	replica.set_meta("dead", false)
	replica.set_meta("fall_count", 0)
	replica.set_meta("health", 100.0)
	replica.set_meta("max_health", 100.0)
	replica.set_meta("body_color", body_color)

	if party_spawn != null:
		party_spawn.call("tint_actor", replica, body_color)
	replica.get_node("HealthBar").visible = true
	game.call("_update_ally_health_bar", replica)
	game.add_child(replica)
	replica.set_meta("last_safe_position", replica.global_position)
	bot_replicas[bot_slot] = replica
	var allied_bots: Array[CharacterBody3D] = game.get("allied_bots")
	allied_bots.append(replica)
	return replica

# Aplica un estado recibido del anfitrión sin ejecutar la lógica de autoridad
# (contador de caídas, misión fallida, etc.), que solo corre en el anfitrión.
func apply_member_state(member: CharacterBody3D, health: float, max_health: float, fall_count: int, flags: int) -> void:
	if member == null or not is_instance_valid(member):
		return
	var downed := (flags & 1) != 0
	var critical := (flags & 2) != 0
	var dead := (flags & 4) != 0
	var pounced := (flags & 8) != 0
	var alive := not downed and not dead
	var applied_max := max_health if max_health > 0.0 else float(member.get_meta("max_health", 100.0))
	var applied_health := clampf(health, 0.0, maxf(1.0, applied_max))
	member.set_meta("max_health", applied_max)
	member.set_meta("health", applied_health)
	member.set_meta("fall_count", fall_count)
	member.set_meta("downed", downed)
	member.set_meta("critical", critical)
	member.set_meta("dead", dead)
	member.set_meta("alive", alive)
	member.set_meta("pounced", pounced)
	if pounced:
		member.velocity = Vector3.ZERO
	# shortcut: el sangrado no viaja en la instantánea; en clientes la barra del
	# derribado se queda llena hasta que llega el flag dead.
	if downed:
		member.set_meta("bleed_health", PartyLifecycle.PARTY_MEMBER_BLEED_HEALTH)
	var player := game.get("player") as CharacterBody3D
	var is_local_player := member == player
	if is_local_player:
		game.set("player_max_health", applied_max)
		game.set("player_health", applied_health)
		if pounced:
			game.set("player_blocking", false)
		if not alive:
			game.set("player_blocking", false)
			game.call("_reset_bandage_progress")
	var collider := member.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var body_mesh := member.get_node_or_null("BodyMesh") as MeshInstance3D
	if dead:
		# Al jugador propio no se le teletransporta al vacío ni se le quita el
		# colisionador: la cámara sigue en la escena y la derrota la decide el
		# anfitrión.
		if is_local_player:
			member.velocity = Vector3.ZERO
			if body_mesh != null:
				body_mesh.visible = false
			var camera = game.get("game_camera")
			if camera != null and not bool(camera.get("death_cam_active")):
				camera.call("start_death_camera", member.position)
		else:
			member.visible = false
			member.position.y = -100.0
		if collider != null and not is_local_player:
			collider.set_deferred("disabled", true)
	elif downed:
		member.rotation.z = PI * 0.5
		member.position.y = maxf(member.position.y, 0.9)
		member.visible = true
		if body_mesh != null:
			body_mesh.visible = true
		if collider != null and not is_local_player:
			collider.set_deferred("disabled", true)
	else:
		member.rotation.z = 0.0
		member.visible = true
		if body_mesh != null:
			body_mesh.visible = true
		if collider != null:
			collider.set_deferred("disabled", false)
	game.call("_update_ally_health_bar", member)

func prune_missing_replicas() -> void:
	var bot_replicas: Dictionary = game.get("bot_replicas")
	var seen: Dictionary = game.get("network_party_seen")
	var allied_bots: Array[CharacterBody3D] = game.get("allied_bots")
	for bot_slot in bot_replicas.keys():
		if seen.has("bot:%d" % int(bot_slot)):
			continue
		var replica := bot_replicas[bot_slot] as CharacterBody3D
		if replica != null and is_instance_valid(replica):
			allied_bots.erase(replica)
			replica.queue_free()
		bot_replicas.erase(bot_slot)

func find_member_by_uid(uid: String) -> CharacterBody3D:
	if uid.is_empty():
		return null
	var player := game.get("player") as CharacterBody3D
	if uid.begins_with("bot:"):
		var bot_slot := int(uid.substr(4))
		var allied_bots: Array[CharacterBody3D] = game.get("allied_bots")
		for ally in allied_bots:
			if ally == null or not is_instance_valid(ally):
				continue
			if ally == player or ally.get_meta("network_player", false):
				continue
			if int(ally.get_meta("party_slot", -1)) == bot_slot:
				return ally
		return null
	if uid.begins_with("peer:"):
		var peer_id := int(uid.substr(5))
		var api := game.call("_network_api") as MultiplayerAPI
		if api != null and peer_id == api.get_unique_id():
			return player
		var remote_players: Dictionary = game.get("remote_players")
		return remote_players.get(peer_id) as CharacterBody3D
	return null
