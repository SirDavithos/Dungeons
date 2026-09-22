extends Game

func _ready() -> void:
	current_mission_id = "bastion"
	current_mission_name = "La caída del bastión"
	super._ready()

func _setup_level_geometry() -> void:
	var arena_floor = get_node_or_null("Floor")
	if arena_floor != null and arena_floor is CSGBox3D:
		arena_floor.size = Vector3(36.0, 1.0, 36.0)
	var castle = get_node_or_null("Castle")
	if castle != null and castle is CSGBox3D:
		castle.position = Vector3(0.0, 2.0, 0.0)
	if player != null:
		player.position = Vector3(0.0, 1.2, 5.0)

func _start_wave() -> void:
	for enemy in enemies:
		if enemy != null and is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	boss_spawner_active = false
	boss_enemy = null
	wave_total = FIRST_WAVE_SIZE + (current_wave - 1) * 3
	wave_kills = 0
	var brute_every = max(1, 4 - current_wave)
	for index in range(wave_total):
		var is_brute = current_wave > 1 and index % brute_every == 0
		var enemy = _spawn_enemy(is_brute, index, false)
		enemies.append(enemy)
	if world_label != null:
		world_label.text = current_mission_name + " - Oleada %d" % current_wave
	if status_label != null:
		status_label.text = "Oleada %d - %d enemigos" % [current_wave, wave_total]
	if objective_label != null:
		objective_label.text = "Misión: %s | Oleada %d/%d" % [current_mission_name, current_wave, TOTAL_WAVES]
