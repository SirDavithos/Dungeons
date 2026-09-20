extends Game

var temple_ritual_started: bool = false

func _ready() -> void:
	current_mission_id = "temple"
	current_mission_name = "Pirámide del ritual"
	super._ready()
	goal_reached = false
	temple_ritual_started = false
	world_label.text = current_mission_name + " - Ascenso"
	if status_label != null:
		status_label.text = "Sube la pirámide y aguanta el ritual"
	if objective_label != null:
		objective_label.text = "Pirámide del ritual: supera la escalada y derrota la invocación final"
	_spawn_wave_anchors()

func _process(delta: float) -> void:
	if not temple_ritual_started and player != null and goal_position != Vector3.ZERO:
		if player.global_position.distance_to(goal_position) < 4.5:
			temple_ritual_started = true
			goal_reached = true
			world_label.text = current_mission_name + " - Oleada 1"
			if status_label != null:
				status_label.text = "Ritual activado: la primera oleada empieza"
			if objective_label != null:
				objective_label.text = "Ritual: aguanta la oleada 1/4"
			current_wave = 1
			_start_wave()
	super._process(delta)

func _setup_level_geometry() -> void:
	var base_floor = get_node_or_null("Floor")
	if base_floor != null and base_floor is CSGBox3D:
		base_floor.size = Vector3(30.0, 1.0, 30.0)
		base_floor.position = Vector3(0.0, 0.0, 0.0)

	for step_index in range(10):
		var step = get_node_or_null("TempleStep_%d" % step_index)
		if step == null:
			step = CSGBox3D.new()
			step.name = "TempleStep_%d" % step_index
			add_child(step)
		if step is CSGBox3D:
			var angle = deg_to_rad(step_index * 38.0)
			var radius = 4.0 + step_index * 1.7
			var x = cos(angle) * radius
			var z = sin(angle) * radius - step_index * 2.2
			step.size = Vector3(10.0 - step_index * 0.6, 1.0, 11.0 - step_index * 0.55)
			step.position = Vector3(x, 0.8 + step_index * 1.2, z)
			step.rotation.y = deg_to_rad(step_index * 18.0)
			step.use_collision = true
			if step.material == null or not step.material is StandardMaterial3D:
				step.material = StandardMaterial3D.new()
			var material = step.material as StandardMaterial3D
			material.albedo_color = Color(0.55, 0.53, 0.7, 1.0)
			material.roughness = 0.85
			material.metallic = 0.15

	if player != null:
		player.position = Vector3(0.0, 1.2, 12.0)
	if camera_3d != null and player != null:
		camera_3d.position = player.position + Vector3(0.0, 6.0, 7.0)

	var ritual_base = get_node_or_null("RitualBase")
	if ritual_base == null:
		ritual_base = CSGBox3D.new()
		ritual_base.name = "RitualBase"
		add_child(ritual_base)
	if ritual_base is CSGBox3D:
		ritual_base.size = Vector3(4.5, 1.0, 4.5)
		ritual_base.position = Vector3(0.0, 0.8 + 10.0 * 1.2, -10.0 * 2.2)
		ritual_base.use_collision = true
		if ritual_base.material == null or not ritual_base.material is StandardMaterial3D:
			ritual_base.material = StandardMaterial3D.new()
		var ritual_material = ritual_base.material as StandardMaterial3D
		ritual_material.albedo_color = Color(0.15, 0.3, 0.8, 1.0)
		ritual_material.emission_enabled = true
		ritual_material.emission = Color(0.15, 0.3, 0.8, 0.9)

	var ritual_stone = get_node_or_null("RitualStone")
	if ritual_stone == null:
		ritual_stone = CSGBox3D.new()
		ritual_stone.name = "RitualStone"
		add_child(ritual_stone)
	if ritual_stone is CSGBox3D:
		ritual_stone.size = Vector3(1.4, 2.0, 1.4)
		ritual_stone.position = ritual_base.position + Vector3(0.0, 1.1, 0.0)
		ritual_stone.use_collision = true
		if ritual_stone.material == null or not ritual_stone.material is StandardMaterial3D:
			ritual_stone.material = StandardMaterial3D.new()
		var stone_material = ritual_stone.material as StandardMaterial3D
		stone_material.albedo_color = Color(0.8, 0.8, 0.9, 1.0)

	if goal_marker == null:
		goal_marker = MeshInstance3D.new()
		var goal_mesh = SphereMesh.new()
		goal_mesh.radius = 0.9
		goal_mesh.height = 1.8
		goal_marker.mesh = goal_mesh
		var goal_material = StandardMaterial3D.new()
		goal_material.albedo_color = Color(0.9, 0.8, 0.2)
		goal_material.emission_enabled = true
		goal_material.emission = Color(0.9, 0.8, 0.2)
		goal_marker.material_override = goal_material
		add_child(goal_marker)
	goal_position = ritual_base.position + Vector3(0.0, 2.0, 0.0)
	goal_marker.position = goal_position

func _spawn_wave_anchors() -> void:
	for orb_data in health_orbs:
		if orb_data != null and orb_data.has("node"):
			var orb = orb_data["node"]
			if orb != null and is_instance_valid(orb):
				orb.queue_free()
	health_orbs.clear()
	var orb_positions = [
		Vector3(7.0, 1.3, 5.0),
		Vector3(-8.0, 2.5, 3.0),
		Vector3(5.0, 4.0, -9.0),
		Vector3(-6.0, 6.0, -8.0),
		Vector3(3.0, 8.5, -11.0),
		Vector3(-5.0, 10.3, -17.0)
	]
	for orb_position in orb_positions:
		_spawn_health_orb(orb_position, 40)

func _start_wave() -> void:
	for enemy in enemies:
		if enemy != null and is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	boss_spawner_active = false
	boss_enemy = null
	wave_kills = 0

	if current_wave == 1:
		wave_total = 6
		for index in range(wave_total):
			var enemy = _spawn_enemy(index % 3 == 0, index, index % 4 == 0)
			enemy.position = Vector3(
				cos(deg_to_rad(index * 50.0)) * (5.0 + (index % 3) * 1.5),
				1.2 + (index % 2),
				sin(deg_to_rad(index * 50.0)) * (5.0 + (index % 3) * 1.5) + 4.0
			)
			enemies.append(enemy)
	elif current_wave == 2:
		wave_total = 8
		for index in range(wave_total):
			var is_brute = index % 2 == 0
			var is_blocker = index % 3 == 2
			var enemy = _spawn_enemy(is_brute, index, is_blocker)
			enemy.position = Vector3(
				cos(deg_to_rad(index * 40.0)) * (6.0 + (index % 2) * 2.0),
				1.2 + (index % 3) * 0.8,
				sin(deg_to_rad(index * 40.0)) * (6.0 + (index % 2) * 2.0) + 2.0
			)
			enemies.append(enemy)
	elif current_wave == 3:
		wave_total = 10
		for index in range(wave_total):
			var is_brute = index % 3 == 0
			var is_blocker = index % 4 == 1
			var enemy = _spawn_enemy(is_brute, index, is_blocker)
			enemy.position = Vector3(
				cos(deg_to_rad(index * 34.0)) * (7.0 + (index % 3) * 2.0),
				1.2 + (index % 4) * 0.8,
				sin(deg_to_rad(index * 34.0)) * (7.0 + (index % 3) * 2.0) - 5.0
			)
			enemies.append(enemy)
	elif current_wave >= 4:
		wave_total = 1
		_spawn_ritual_boss()
		return
	else:
		wave_total = 6

	if world_label != null:
		world_label.text = current_mission_name + " - Oleada %d" % current_wave
	if status_label != null:
		status_label.text = "Oleada %d - %d enemigos" % [current_wave, wave_total]
	if objective_label != null:
		objective_label.text = "Ritual: aguanta la ola %d/%d" % [current_wave, _get_total_waves_for_mission()]
	if current_wave < _get_total_waves_for_mission():
		_spawn_wave_anchors()

func _spawn_ritual_boss() -> void:
	if boss_spawner_active:
		return
	boss_spawner_active = true
	var ritual_base = get_node_or_null("RitualBase")
	var ritual_position = Vector3.ZERO
	if ritual_base != null and ritual_base is CSGBox3D:
		ritual_position = ritual_base.global_position + Vector3(0.0, 2.4, 0.0)
	else:
		ritual_position = goal_position if goal_position != Vector3.ZERO else Vector3(0.0, 4.0, -20.0)
	var boss = CharacterBody3D.new()
	boss.name = "RitualBoss"
	boss.position = ritual_position
	boss.set_meta("alive", true)
	boss.set_meta("health", 220.0)
	boss.set_meta("max_health", 220.0)
	boss.set_meta("damage", 24.0)
	boss.set_meta("move_speed", 1.9)
	boss.set_meta("boss", true)
	boss.set_meta("attack_pattern", "ritual")
	boss.set_meta("defeated_by_player", false)
	boss.set_meta("fell", false)

	var mesh = MeshInstance3D.new()
	var capsule = CapsuleMesh.new()
	capsule.radius = 1.3
	capsule.height = 3.2
	mesh.mesh = capsule
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.7, 0.95)
	material.emission_enabled = true
	material.emission = Color(0.2, 0.7, 0.95)
	mesh.material_override = material
	boss.add_child(mesh)

	var collider = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 1.3
	shape.height = 3.2
	collider.shape = shape
	boss.add_child(collider)

	_create_facing_indicator(boss, Color(0.2, 0.7, 0.95))
	add_child(boss)
	boss_enemy = boss
	enemies.append(boss)
	world_label.text = current_mission_name + " - Invocación final"
	if status_label != null:
		status_label.text = "Invocación final: aguanta y derrota al boss"
	if objective_label != null:
		objective_label.text = "Boss final: destruye la invocación ritual"
