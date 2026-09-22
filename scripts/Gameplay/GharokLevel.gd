extends Game

func _ready() -> void:
	current_mission_id = "gharok"
	current_mission_name = "Minas de Gharok"
	super._ready()
	world_label.text = current_mission_name + " - Pasillo"
	if status_label != null:
		status_label.text = "Avanza por el pasillo"
	if objective_label != null:
		objective_label.text = "Minas de Gharok: llega a la sala final"

func _setup_level_geometry() -> void:
	var arena_floor = get_node_or_null("Floor")
	if arena_floor != null and arena_floor is CSGBox3D:
		arena_floor.size = Vector3(8.0, 1.0, 42.0)
		arena_floor.position = Vector3(0.0, 0.0, 0.0)

	for child in get_children():
		if child.name.begins_with("GharokWall_"):
			child.queue_free()

	var left_wall = get_node_or_null("GharokLeftWall")
	if left_wall == null:
		left_wall = CSGBox3D.new()
		left_wall.name = "GharokLeftWall"
		add_child(left_wall)
	if left_wall is CSGBox3D:
		left_wall.size = Vector3(0.9, 4.0, 42.0)
		left_wall.position = Vector3(-4.2, 2.0, 0.0)
		if left_wall.material == null or not left_wall.material is StandardMaterial3D:
			left_wall.material = StandardMaterial3D.new()
		var left_wall_material = left_wall.material as StandardMaterial3D
		left_wall_material.albedo_color = Color(0.28, 0.24, 0.22, 1.0)

	var right_wall = get_node_or_null("GharokRightWall")
	if right_wall == null:
		right_wall = CSGBox3D.new()
		right_wall.name = "GharokRightWall"
		add_child(right_wall)
	if right_wall is CSGBox3D:
		right_wall.size = Vector3(0.9, 4.0, 42.0)
		right_wall.position = Vector3(4.2, 2.0, 0.0)
		if right_wall.material == null or not right_wall.material is StandardMaterial3D:
			right_wall.material = StandardMaterial3D.new()
		var right_wall_material = right_wall.material as StandardMaterial3D
		right_wall_material.albedo_color = Color(0.28, 0.24, 0.22, 1.0)

	var final_room = get_node_or_null("GharokFinalRoom")
	if final_room != null and final_room is CSGBox3D:
		final_room.position = Vector3(0.0, 1.92, -28.5)
		final_room.size = Vector3(14.0, 1.0, 12.0)
		goal_position = final_room.global_position + Vector3(0.0, 1.2, -1.5)
	else:
		goal_position = Vector3(0.0, 1.2, -30.0)

	var boss_door = get_node_or_null("GharokBossDoor")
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
		add_child(goal_marker)
	goal_marker.position = goal_position

	if player != null:
		player.position = Vector3(0.0, 1.2, 18.0)
	if player != null and camera_3d != null:
		camera_3d.position = player.position + Vector3(0.0, 6.0, 7.0)

func _start_wave() -> void:
	for enemy in enemies:
		if enemy != null and is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	boss_spawner_active = false
	boss_enemy = null
	var corridor_enemies = [Vector3(0.0, 1.2, 8.0), Vector3(-2.0, 1.2, 3.5), Vector3(2.0, 1.2, -2.0)]
	for index in range(corridor_enemies.size()):
		var enemy = _spawn_enemy(false, index, index == 1)
		enemy.position = corridor_enemies[index]
		enemies.append(enemy)
	world_label.text = current_mission_name + " - Pasillo"
	if status_label != null:
		status_label.text = "Avanza por el pasillo"
	if objective_label != null:
		objective_label.text = "Minas de Gharok: llega a la sala final"
	goal_reached = false
