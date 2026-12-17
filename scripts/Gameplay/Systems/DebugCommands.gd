class_name DebugCommands
extends Node3D

## Comandos de la consola de desarrollo sobre la partida. Solo se ejecutan
## donde se simulan los enemigos (anfitrión o partida local); los clientes no
## pueden invocarlos. Escena instanciada por `Game` en `_ready`, como el HUD.

const EnemyCatalogScript = preload("res://scripts/Gameplay/Enemies/EnemyCatalog.gd")

var game: Node3D

func setup(host: Node3D) -> void:
	game = host

func spawn_enemy(kind: String, count: int = 1) -> int:
	var player := game.get("player") as CharacterBody3D
	var enemy_system = game.get("enemy_system")
	if not bool(game.call("_simulates_enemies")) or player == null or enemy_system == null:
		return 0
	var normalized := kind.to_lower()
	var is_boss := normalized == "boss" or normalized == "ritual_boss"
	if not is_boss and not EnemyCatalogScript.has_definition(normalized):
		return -1
	var amount := clampi(count, 1, 20)
	var spawned := 0
	var enemies: Array = game.get("enemies")
	for index in range(amount):
		var enemy: CharacterBody3D = null
		if is_boss:
			enemy = enemy_system.call("spawn_replica", normalized)
		else:
			enemy = game.call("_spawn_enemy", normalized, enemies.size() + index)
		if enemy == null:
			break
		var angle := randf() * TAU
		var radius := randf_range(4.0, 7.0)
		if is_boss:
			radius = randf_range(6.0, 9.0)
		enemy.position = player.global_position + Vector3(cos(angle) * radius, 1.2, sin(angle) * radius)
		enemies.append(enemy)
		spawned += 1
	return spawned

func kill_all_enemies() -> int:
	if not bool(game.call("_simulates_enemies")):
		return 0
	var enemy_system = game.get("enemy_system")
	var enemies: Array = game.get("enemies")
	var killed := 0
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if not bool(enemy.get_meta("alive", false)):
			continue
		if enemy_system != null:
			enemy_system.call("interrupt_pounce", enemy)
		enemy.set_meta("alive", false)
		enemy.visible = false
		enemy.position.y = -100.0
		game.set("enemies_killed", int(game.get("enemies_killed")) + 1)
		game.set("wave_kills", int(game.get("wave_kills")) + 1)
		killed += 1
		if game.get("boss_enemy") == enemy:
			var flow = game.get("mission_flow")
			if flow != null:
				flow.call("mark_boss_defeated", enemy)
	game.call("_update_hud")
	return killed

func heal_party() -> int:
	if not bool(game.call("_simulates_enemies")):
		return 0
	var healed := 0
	var player := game.get("player") as CharacterBody3D
	if player != null and is_instance_valid(player):
		heal_member(player)
		healed += 1
	var allied_bots: Array[CharacterBody3D] = game.get("allied_bots")
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally):
			continue
		heal_member(ally)
		healed += 1
	game.call("_update_hud")
	return healed

## Solo consola de desarrollo: no se muestra en el HUD para no revelar
## información que el jugador debe deducir del comportamiento enemigo.
func awareness_summary() -> String:
	var enemy_system = game.get("enemy_system")
	if enemy_system == null:
		return ""
	return str(enemy_system.call("describe_awareness"))

func heal_member(member: CharacterBody3D) -> void:
	var max_health := float(member.get_meta("max_health", 100.0))
	member.set_meta("health", max_health)
	member.set_meta("downed", false)
	member.set_meta("critical", false)
	member.set_meta("dead", false)
	member.set_meta("alive", true)
	member.set_meta("fall_count", 0)
	member.visible = true
	if member == game.get("player"):
		game.set("player_health", max_health)
		game.set("player_mana", float(game.get("player_max_mana")))
