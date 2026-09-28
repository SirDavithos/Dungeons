extends Game

func _ready() -> void:
	current_mission_id = "gharok"
	current_mission_name = "Minas de Gharok"
	super._ready()
	var final_room = get_node_or_null("GharokFinalRoom") as CSGBox3D
	if final_room != null:
		goal_position = final_room.global_position + Vector3(0.0, 1.2, -1.5)
	world_label.text = current_mission_name + " - Pasillo"
	if status_label != null:
		status_label.text = "Avanza por el pasillo"
	if objective_label != null:
		objective_label.text = "Minas de Gharok: llega a la sala final"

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
