extends Game

var temple_ritual_started: bool = false
var guardians_defeated: bool = false

func _ready() -> void:
	# CRUCIAL: Definimos la ID ANTES de llamar al padre.
	# Así Game.gd sabrá que es "temple" y NO ejecutará _start_wave() por defecto.
	current_mission_id = "temple"
	current_mission_name = "Pirámide del ritual"
	
	# Ahora sí inicializamos la clase base
	super._ready()
	
	# Inicializamos las variables de control del Templo
	goal_reached = false
	temple_ritual_started = false
	guardians_defeated = false
	
	# Actualizamos la interfaz para la fase inicial de limpieza
	world_label.text = current_mission_name + " - Limpia la entrada"
	if status_label != null:
		status_label.text = "Derrota a los guardianes de la base"
	if objective_label != null:
		objective_label.text = "Objetivo: elimina a la guardia inicial para poder subir"
		
	_spawn_wave_anchors()
	_spawn_initial_guardians()

# Función para crear los enemigos estáticos abajo
func _spawn_initial_guardians() -> void:
	var guardian_positions = [
		Vector3(0.0, 1.2, 8.0),   # Guardián central
		Vector3(-4.0, 1.2, 9.0),  # Guardián izquierdo
		Vector3(4.0, 1.2, 9.0)    # Guardián derecho
	]
	
	wave_total = guardian_positions.size()
	wave_kills = 0
	
	for index in range(guardian_positions.size()):
		# Usamos el generador de la clase padre: _spawn_enemy(es_brute, id, es_blocker)
		var guardian = _spawn_enemy(index == 0, index, false) # El primero será un Bruto (rojo)
		guardian.position = guardian_positions[index]
		enemies.append(guardian)
		
	if enemy_health_bar != null:
		enemy_health_bar.max_value = float(wave_total)
		enemy_health_bar.value = 0.0

func _process(delta: float) -> void:
	# FASE 1: Monitorear la derrota de la guardia inicial en el suelo
	if not guardians_defeated:
		var alive_guardians = 0
		for enemy in enemies:
			if enemy != null and is_instance_valid(enemy) and enemy.get_meta("alive", false):
				alive_guardians += 1
		
		if alive_guardians == 0 and wave_kills >= wave_total:
			guardians_defeated = true
			enemies.clear() 
			wave_kills = 0  
			wave_total = 0 # <--- Ponemos la cuota a 0 para congelar el sistema de la clase padre
			
			world_label.text = current_mission_name + " - Ascenso"
			if status_label != null:
				status_label.text = "Sube a la cima de la pirámide"
			if objective_label != null:
				objective_label.text = "Objetivo: ve al altar ceremonial en la cima"

	# FASE 2: Desatar el ritual cuando los guardianes estén muertos Y el jugador pise el altar
	if guardians_defeated and not temple_ritual_started and player != null and goal_position != Vector3.ZERO:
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
	# El suelo, los escalones (0-9), la RitualBase y la RitualStone se manejan visualmente en la escena.
	var ritual_base = get_node_or_null("RitualBase")
	
	if player != null:
		player.position = Vector3(0.0, 1.2, 12.0)
	if camera_3d != null and player != null:
		camera_3d.position = player.position + Vector3(0.0, 6.0, 7.0)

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
		
	if ritual_base != null:
		goal_position = ritual_base.position + Vector3(0.0, 2.0, 0.0)
	else:
		goal_position = Vector3(0.0, 12.8, -22.0)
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
	
	if ritual_base != null:
		# Elevamos un poco más la posición (+ 3.0 en Y) para que caiga limpiamente 
		# sobre la plataforma sin colisionar o traspasar el suelo al aparecer
		ritual_position = ritual_base.global_position + Vector3(0.0, 3.0, 0.0)
	else:
		ritual_position = goal_position if goal_position != Vector3.ZERO else Vector3(0.0, 15.0, -22.0)
		
	var boss = CharacterBody3D.new()
	boss.name = "RitualBoss"
	
	# Inicializamos las físicas a cero antes de moverlo para evitar aceleraciones fantasma
	if "velocity" in boss:
		boss.velocity = Vector3.ZERO
		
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
	
	if world_label != null:
		world_label.text = current_mission_name + " - Invocación"
	if status_label != null:
		status_label.text = "Invocación final: aguanta y derrota al boss"
	if objective_label != null:
		objective_label.text = "Boss final: destruye la invocación ritual"
