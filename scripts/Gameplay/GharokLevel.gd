extends "res://scripts/Gameplay/Game.gd"

var gharok_wolf_spawned: bool = false
var gharok_wolf: CharacterBody3D

func _ready() -> void:
	current_mission_id = "gharok"
	current_mission_name = "Minas de Gharok"
	super._ready()
	var final_room = get_node_or_null("GharokFinalRoom") as CSGBox3D
	if goal_marker != null:
		goal_position = goal_marker.global_position
	elif final_room != null:
		goal_position = final_room.global_position + Vector3(0.0, 1.2, -1.5)
	world_label.text = "%s - %s" % [tr("UI_MISSION_GHAROK"), tr("UI_GHAROK_ACCESS_CORRIDOR")]
	if status_label != null:
		status_label.text = tr("UI_GHAROK_CORRIDOR_STATUS")
	if objective_label != null:
		objective_label.text = tr("UI_GHAROK_REACH_FINAL_ROOM")

func _start_wave() -> void:
	if not _simulates_enemies():
		return
	gharok_wolf_spawned = false
	gharok_wolf = null
	for enemy in enemies:
		if enemy != null and is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	boss_spawner_active = false
	boss_defeated = false
	boss_enemy = null
	var corridor_enemies = [Vector3(0.0, 1.2, 8.0), Vector3(-2.0, 1.2, 3.5), Vector3(2.0, 1.2, -2.0)]
	for index in range(corridor_enemies.size()):
		var enemy = _spawn_enemy("goblin_warrior" if index == 1 else "goblin_melee", index)
		enemy.position = corridor_enemies[index]
		enemies.append(enemy)
	world_label.text = "%s - %s" % [tr("UI_MISSION_GHAROK"), tr("UI_GHAROK_ACCESS_CORRIDOR")]
	if status_label != null:
		status_label.text = tr("UI_GHAROK_CORRIDOR_STATUS")
	if objective_label != null:
		objective_label.text = tr("UI_GHAROK_REACH_FINAL_ROOM")
	goal_reached = false

func _check_mission_end() -> void:
	if not gharok_wolf_spawned and _all_level_enemies_defeated():
		var spawn_marker := get_node("GharokWolfSpawn") as Marker3D
		gharok_wolf = _spawn_enemy("goblin_trained_wolf", enemies.size(), spawn_marker.position)
		if gharok_wolf != null:
			enemies.append(gharok_wolf)
			gharok_wolf_spawned = true
	if gharok_wolf != null and is_instance_valid(gharok_wolf) and bool(gharok_wolf.get_meta("alive", false)):
		return
	super._check_mission_end()

func _all_level_enemies_defeated() -> bool:
	if enemies.is_empty():
		return false
	for enemy in enemies:
		if enemy != null and is_instance_valid(enemy) and bool(enemy.get_meta("alive", false)):
			return false
	return true
