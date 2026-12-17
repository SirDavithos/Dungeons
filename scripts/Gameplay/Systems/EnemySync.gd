class_name EnemySync
extends RefCounted

const NETWORK_SNAPSHOT_CHUNK_BYTES: int = 1000
const SNAPSHOT_BATCH_RESET_THRESHOLD: int = 1000

var game: Node3D

func setup(owner: Node3D) -> void:
	game = owner

func send_enemy_snapshot() -> void:
	var entries: Array = []
	var enemies: Array[CharacterBody3D] = game.get("enemies")
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy) or not enemy.is_inside_tree():
			continue
		var enemy_id := ensure_network_enemy_id(enemy)
		var enemy_position := enemy.global_position
		# Formato compacto: un array por enemigo en vez de un diccionario con
		# claves de texto, que ocupaba el doble de espacio en el paquete.
		entries.append([
			enemy_id,
			network_enemy_kind(enemy),
			enemy_position.x,
			enemy_position.y,
			enemy_position.z,
			float(enemy.get_meta("health", 0.0)),
			float(enemy.get_meta("max_health", 0.0)),
			bool(enemy.get_meta("alive", false)),
			str(enemy.get_meta("pounce_state", "")),
		])
	var chunks := split_snapshot_entries(entries)
	var batch := int(game.get("network_snapshot_batch")) + 1
	game.set("network_snapshot_batch", batch)
	var chunk_count := chunks.size()
	for chunk_index in range(chunk_count):
		game.call("_rpc_enemy_snapshot_chunk", batch, chunk_index, chunk_count, chunks[chunk_index])

# Divide la instantánea en trozos que quepan por debajo del MTU de ENet.
func split_snapshot_entries(entries: Array) -> Array:
	var chunks: Array = []
	var current: Array = []
	var current_size: int = 0
	for entry in entries:
		var entry_size := var_to_bytes(entry).size() + 8
		if not current.is_empty() and current_size + entry_size > NETWORK_SNAPSHOT_CHUNK_BYTES:
			chunks.append(current)
			current = []
			current_size = 0
		current.append(entry)
		current_size += entry_size
	if not current.is_empty():
		chunks.append(current)
	if chunks.is_empty():
		# Un lote vacío también viaja: es lo que elimina las réplicas que ya
		# no existen en el anfitrión.
		chunks.append([])
	return chunks

func ensure_network_enemy_id(enemy: CharacterBody3D) -> int:
	if enemy.has_meta("network_enemy_id"):
		return int(enemy.get_meta("network_enemy_id"))
	var next_id := int(game.get("next_network_enemy_id")) + 1
	game.set("next_network_enemy_id", next_id)
	enemy.set_meta("network_enemy_id", next_id)
	return next_id

func network_enemy_kind(enemy: CharacterBody3D) -> String:
	var explicit_kind := str(enemy.get_meta("network_kind", ""))
	if not explicit_kind.is_empty():
		return explicit_kind
	if enemy.get_meta("boss", false):
		if str(enemy.get_meta("attack_pattern", "")) == "ritual":
			return "ritual_boss"
		return "boss"
	return str(enemy.get_meta("type", "goblin_melee"))

func receive_snapshot_chunk(batch_id: int, chunk_index: int, chunk_count: int, entries: Array) -> void:
	var received := int(game.get("network_snapshot_batch_received"))
	if batch_id < received:
		# Un lote antiguo solo es aceptable si el contador del anfitrión se ha
		# reiniciado por un cambio de escena: en ese caso lo tratamos como
		# lote nuevo en vez de congelar la sincronización.
		if (received - batch_id) < SNAPSHOT_BATCH_RESET_THRESHOLD:
			return
	var chunks_seen: Dictionary = game.get("network_snapshot_chunks")
	var seen: Dictionary = game.get("network_snapshot_seen")
	if batch_id != received:
		game.set("network_snapshot_batch_received", batch_id)
		chunks_seen.clear()
		seen.clear()
	chunks_seen[chunk_index] = true
	for entry in entries:
		apply_snapshot_entry(entry)
	if chunks_seen.size() < chunk_count:
		# Lote incompleto (se perdió un trozo): se actualizan los enemigos
		# recibidos pero no se elimina ninguna réplica.
		return
	prune_missing_enemies()
	chunks_seen.clear()
	seen.clear()

func apply_snapshot_entry(entry: Variant) -> void:
	if typeof(entry) != TYPE_ARRAY:
		return
	var values := entry as Array
	if values.size() < 8:
		return
	var enemy_id := int(values[0])
	if enemy_id < 0:
		return
	var seen: Dictionary = game.get("network_snapshot_seen")
	seen[enemy_id] = true
	var network_enemies: Dictionary = game.get("network_enemies")
	var enemies: Array[CharacterBody3D] = game.get("enemies")
	var is_new := false
	var enemy := network_enemies.get(enemy_id) as CharacterBody3D
	if enemy == null or not is_instance_valid(enemy):
		enemy = spawn_enemy_replica(str(values[1]))
		if enemy == null:
			return
		is_new = true
		enemy.set_meta("network_enemy_id", enemy_id)
		enemy.set_meta("network_replica", true)
		enemy.name = "NetworkEnemy_%d" % enemy_id
		network_enemies[enemy_id] = enemy
		enemies.append(enemy)
		if enemy.get_meta("boss", false):
			game.set("boss_enemy", enemy)
	if not enemy.is_inside_tree():
		return
	var alive := bool(values[7])
	var target_position := Vector3(float(values[2]), float(values[3]), float(values[4]))
	if alive and not is_new:
		enemy.global_position = enemy.global_position.lerp(target_position, 0.35)
	else:
		# Primera aparición o muerte: posición exacta, sin interpolar.
		enemy.global_position = target_position
	enemy.set_meta("health", float(values[5]))
	var reported_max_health := float(values[6])
	if reported_max_health > 0.0:
		enemy.set_meta("max_health", reported_max_health)
	enemy.set_meta("alive", alive)
	enemy.visible = alive
	var pounce_state := str(values[8]) if values.size() > 8 else ""
	var enemy_system = game.get("enemy_system")
	if enemy_system != null:
		enemy_system.call("apply_pounce_snapshot", enemy, pounce_state)
	if not alive and game.get("boss_enemy") == enemy:
		game.set("boss_defeated", true)

func prune_missing_enemies() -> void:
	var network_enemies: Dictionary = game.get("network_enemies")
	var seen: Dictionary = game.get("network_snapshot_seen")
	var enemies: Array[CharacterBody3D] = game.get("enemies")
	for enemy_id in network_enemies.keys():
		if seen.has(enemy_id):
			continue
		var stale := network_enemies[enemy_id] as CharacterBody3D
		if stale != null and is_instance_valid(stale):
			enemies.erase(stale)
			if game.get("boss_enemy") == stale:
				game.set("boss_defeated", true)
				game.set("boss_enemy", null)
			stale.queue_free()
		network_enemies.erase(enemy_id)

func spawn_enemy_replica(kind: String) -> CharacterBody3D:
	var enemy_system = game.get("enemy_system")
	return enemy_system.call("spawn_replica", kind) if enemy_system != null else null

func send_session_state() -> void:
	var world_label := game.get("world_label") as Label3D
	var status_label := game.get("status_label") as Label
	var objective_label := game.get("objective_label") as Label
	var state := {
		"wave": int(game.get("current_wave")),
		"total": int(game.get("wave_total")),
		"kills": int(game.get("wave_kills")),
		"total_kills": int(game.get("enemies_killed")),
		"goal": bool(game.get("goal_reached")),
		"world": world_label.text if world_label != null else "",
		"status": status_label.text if status_label != null else "",
		"objective": objective_label.text if objective_label != null else "",
		"victory": bool(game.get("victory")),
		"defeat": bool(game.get("defeat")),
	}
	var last: Dictionary = game.get("last_session_state")
	if state == last:
		return
	game.set("last_session_state", state.duplicate(true))
	game.call("_rpc_session_state", state)

func apply_session_state(state: Dictionary) -> void:
	var world_label := game.get("world_label") as Label3D
	var status_label := game.get("status_label") as Label
	var objective_label := game.get("objective_label") as Label
	game.set("current_wave", int(state.get("wave", int(game.get("current_wave")))))
	game.set("wave_total", int(state.get("total", int(game.get("wave_total")))))
	game.set("wave_kills", int(state.get("kills", int(game.get("wave_kills")))))
	game.set("enemies_killed", int(state.get("total_kills", int(game.get("enemies_killed")))))
	game.set("goal_reached", bool(state.get("goal", bool(game.get("goal_reached")))))
	if world_label != null:
		world_label.text = str(state.get("world", world_label.text))
	if status_label != null:
		status_label.text = str(state.get("status", status_label.text))
	if objective_label != null:
		objective_label.text = str(state.get("objective", objective_label.text))
	if bool(state.get("victory", false)) and not bool(game.get("victory")):
		game.set("victory", true)
		game.call("_result_message", "Misión completada")
	if bool(state.get("defeat", false)) and not bool(game.get("defeat")):
		game.set("defeat", true)
		game.call("_result_message", "Misión fallida")

func find_enemy_by_network_id(enemy_id: int) -> CharacterBody3D:
	var enemies: Array[CharacterBody3D] = game.get("enemies")
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if int(enemy.get_meta("network_enemy_id", -1)) == enemy_id:
			return enemy
	return null
