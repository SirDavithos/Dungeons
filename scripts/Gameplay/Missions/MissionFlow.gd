class_name MissionFlow
extends RefCounted

var game: Node

func setup(game_owner: Node) -> void:
	game = game_owner

func update_objective() -> void:
	var current_mission_id = str(game.get("current_mission_id"))
	var status_label = game.get("status_label") as Label
	var objective_label = game.get("objective_label") as Label
	var world_label = game.get("world_label") as Label3D
	if current_mission_id == "gharok":
		_update_gharok_objective(status_label, objective_label, world_label)
		return
	if current_mission_id == "temple":
		_update_temple_objective(status_label, objective_label)
		return
	if objective_label != null:
		objective_label.text = tr("UI_WAVE_ENEMIES") % [
			int(game.get("current_wave")),
			int(game.call("_get_total_waves_for_mission")),
			int(game.get("wave_kills")),
			int(game.get("wave_total"))
		]

func _update_gharok_objective(status_label: Label, objective_label: Label, world_label: Label3D) -> void:
	var player = game.get("player") as CharacterBody3D
	var goal_position: Vector3 = game.get("goal_position")
	var goal_marker = game.get("goal_marker")
	if player == null:
		return
	if goal_marker != null:
		goal_marker.position = goal_position
	if not bool(game.get("goal_reached")) and player.global_position.distance_to(goal_position) < 3.8:
		game.set("goal_reached", true)
		if status_label != null:
			status_label.text = tr("UI_GHAROK_FINAL_ROOM_BOSS")
		return
	if not bool(game.get("goal_reached")):
		if status_label != null:
			status_label.text = tr("UI_GHAROK_CORRIDOR_STATUS")
		if world_label != null:
			world_label.text = tr("UI_MISSION_GHAROK") + " - " + tr("UI_GHAROK_ACCESS_CORRIDOR")
	if objective_label != null:
		objective_label.text = tr("UI_GHAROK_REACH_BOSS_ROOM")

func _update_temple_objective(status_label: Label, objective_label: Label) -> void:
	if objective_label != null:
		objective_label.text = tr("UI_OBJECTIVE_REACH_RITUAL_AREA")
	if status_label != null:
		status_label.text = tr("UI_OBJECTIVE_ACTIVATE_RITUAL")

func is_mission_complete() -> bool:
	if bool(game.get("victory")) or bool(game.get("defeat")):
		return true
	var current_mission_id = str(game.get("current_mission_id"))
	if current_mission_id == "gharok":
		var goal_reached = bool(game.get("goal_reached"))
		if goal_reached and bool(game.get("boss_defeated")):
			return true
		var boss_enemy = game.get("boss_enemy") as CharacterBody3D
		if goal_reached and boss_enemy != null and is_instance_valid(boss_enemy):
			return not boss_enemy.get_meta("alive", false)
		return false
	if current_mission_id == "temple":
		var boss_enemy = game.get("boss_enemy") as CharacterBody3D
		if boss_enemy != null and is_instance_valid(boss_enemy):
			return not boss_enemy.get_meta("alive", false)
		return false
	var alive_enemies = 0
	for enemy in game.get("enemies") as Array:
		if enemy != null and is_instance_valid(enemy) and enemy.get_meta("alive", false):
			alive_enemies += 1
	return alive_enemies == 0 and int(game.get("wave_kills")) >= int(game.get("wave_total"))

func setup_level_geometry() -> void:
	var current_mission_id = str(game.get("current_mission_id"))
	if current_mission_id != "gharok":
		return
	var arena_floor = game.get_node_or_null("Floor")
	if arena_floor != null and arena_floor is CSGBox3D:
		arena_floor.size = Vector3(8.0, 1.0, 42.0)
		arena_floor.position = Vector3(0.0, 0.0, 0.0)
	var goal_marker = game.get("goal_marker")
	var goal_position: Vector3 = game.get("goal_position")
	var gharok_final_room = game.get_node_or_null("GharokFinalRoom")
	if goal_marker != null and goal_marker is MeshInstance3D:
		goal_position = goal_marker.global_position
	elif gharok_final_room != null and gharok_final_room is CSGBox3D:
		goal_position = gharok_final_room.global_position + Vector3(0.0, 1.2, -1.5)
	else:
		goal_position = Vector3(0.0, 1.2, -30.0)
	game.set("goal_position", goal_position)
	var left_wall = game.get_node_or_null("GharokLeftWall")
	if left_wall == null:
		left_wall = CSGBox3D.new()
		left_wall.name = "GharokLeftWall"
		game.add_child(left_wall)
	if left_wall is CSGBox3D:
		left_wall.size = Vector3(0.9, 4.0, 42.0)
		left_wall.position = Vector3(-4.2, 2.0, 0.0)
		if left_wall.material == null or not left_wall.material is StandardMaterial3D:
			left_wall.material = StandardMaterial3D.new()
		var left_wall_material = left_wall.material as StandardMaterial3D
		left_wall_material.albedo_color = Color(0.28, 0.24, 0.22, 1.0)
	var right_wall = game.get_node_or_null("GharokRightWall")
	if right_wall == null:
		right_wall = CSGBox3D.new()
		right_wall.name = "GharokRightWall"
		game.add_child(right_wall)
	if right_wall is CSGBox3D:
		right_wall.size = Vector3(0.9, 4.0, 42.0)
		right_wall.position = Vector3(4.2, 2.0, 0.0)
		if right_wall.material == null or not right_wall.material is StandardMaterial3D:
			right_wall.material = StandardMaterial3D.new()
		var right_wall_material = right_wall.material as StandardMaterial3D
		right_wall_material.albedo_color = Color(0.28, 0.24, 0.22, 1.0)
	if gharok_final_room != null and gharok_final_room is CSGBox3D:
		gharok_final_room.position = Vector3(0.0, 1.92, -28.5)
		gharok_final_room.size = Vector3(14.0, 1.0, 12.0)
	var boss_door = game.get_node_or_null("GharokBossDoor")
	if boss_door != null and boss_door is CSGBox3D:
		boss_door.position = Vector3(0.22, 1.11, -20.94)
		boss_door.size = Vector3(8.0, 4.0, 0.8)
	if goal_marker == null:
		goal_marker = MeshInstance3D.new()
		var goal_sphere = SphereMesh.new()
		goal_sphere.radius = 1.2
		goal_sphere.height = 2.4
		goal_marker.mesh = goal_sphere
		var goal_material = StandardMaterial3D.new()
		goal_material.albedo_color = Color(0.9, 0.75, 0.2)
		goal_material.emission_enabled = true
		goal_material.emission = Color(0.9, 0.75, 0.2)
		goal_marker.material_override = goal_material
		goal_marker.position = goal_position
		game.add_child(goal_marker)
	else:
		goal_marker.position = goal_position
		if goal_marker.get_parent() == null:
			game.add_child(goal_marker)
	game.set("goal_marker", goal_marker)
