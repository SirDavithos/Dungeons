extends "res://scripts/Gameplay/Game.gd"

var temple_ritual_started: bool = false
var guardians_defeated: bool = false

func _ready() -> void:
	# CRUCIAL: Definimos la ID ANTES de llamar al padre.
	# Así Game.gd sabrá que es "temple" y NO ejecutará _start_wave() por defecto.
	current_mission_id = "temple"
	current_mission_name = "Pirámide del ritual"
	
	# Ahora sí inicializamos la clase base
	super._ready()
	var ritual_base = get_node_or_null("RitualBase") as CSGBox3D
	if ritual_base != null:
		goal_position = ritual_base.global_position + Vector3(0.0, 2.0, 0.0)
	
	# Inicializamos las variables de control del Templo
	goal_reached = false
	temple_ritual_started = false
	guardians_defeated = false
	
	# Actualizamos la interfaz para la fase inicial de limpieza
	world_label.text = "%s - %s" % [tr("UI_TEMPLE_RITUAL_PYRAMID"), tr("UI_TEMPLE_CLEAR_ENTRANCE")]
	if status_label != null:
		status_label.text = tr("UI_TEMPLE_DEFEAT_GUARDIANS")
	if objective_label != null:
		objective_label.text = tr("UI_TEMPLE_CLEAR_GUARDIANS")
		
	_spawn_wave_anchors()
	_spawn_initial_guardians()

# Función para crear los enemigos estáticos abajo
func _spawn_initial_guardians() -> void:
	if not _simulates_enemies():
		return
	var guardian_positions = [
		Vector3(0.0, 1.2, 8.0),   # Guardián central
		Vector3(-4.0, 1.2, 9.0),  # Guardián izquierdo
		Vector3(4.0, 1.2, 9.0)    # Guardián derecho
	]
	
	wave_total = guardian_positions.size()
	wave_kills = 0
	
	for index in range(guardian_positions.size()):
		# Usamos el generador de la clase padre: _spawn_enemy(id, index)
		var guardian = _spawn_enemy("goblin_warrior" if index == 0 else "goblin_melee", index) # El primero será un guerrero (rojo)
		guardian.position = guardian_positions[index]
		enemies.append(guardian)

func _process(delta: float) -> void:
	if not is_inside_tree() or player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	# Los clientes no dirigen las fases del templo: reciben el estado del anfitrión.
	if not _simulates_enemies():
		super._process(delta)
		return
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
			
			world_label.text = "%s - %s" % [tr("UI_TEMPLE_RITUAL_PYRAMID"), tr("UI_TEMPLE_ASCENT")]
			if status_label != null:
				status_label.text = tr("UI_TEMPLE_CLIMB_PYRAMID")
			if objective_label != null:
				objective_label.text = tr("UI_TEMPLE_REACH_ALTAR")

	# FASE 2: Desatar el ritual cuando los guardianes estén muertos Y el jugador pise el altar
	if guardians_defeated and not temple_ritual_started and player != null and goal_position != Vector3.ZERO:
		if player.global_position.distance_to(goal_position) < 4.5:
			temple_ritual_started = true
			goal_reached = true
			
			world_label.text = "%s - %s" % [tr("UI_TEMPLE_RITUAL_PYRAMID"), tr("UI_WAVE_NUMBER") % 1]
			if status_label != null:
				status_label.text = tr("UI_TEMPLE_RITUAL_STARTED")
			if objective_label != null:
				objective_label.text = tr("UI_TEMPLE_HOLD_WAVE") % [1, _get_total_waves_for_mission()]
				
			current_wave = 1
			_start_wave() 
			
	super._process(delta)

	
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
	if not _simulates_enemies():
		return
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
			var enemy = _spawn_enemy(
				"goblin_archer" if index % 5 == 4 else ("goblin_warrior" if index % 3 == 0 else "goblin_melee"),
				index
			)
			enemy.position = Vector3(
				cos(deg_to_rad(index * 50.0)) * (5.0 + (index % 3) * 1.5),
				1.2 + (index % 2),
				sin(deg_to_rad(index * 50.0)) * (5.0 + (index % 3) * 1.5) + 4.0
			)
			enemies.append(enemy)
	elif current_wave == 2:
		wave_total = 8
		for index in range(wave_total):
			var enemy = _spawn_enemy(
				"goblin_archer" if index % 4 == 3 else ("goblin_warrior" if index % 2 == 0 else "goblin_melee"),
				index
			)
			enemy.position = Vector3(
				cos(deg_to_rad(index * 40.0)) * (6.0 + (index % 2) * 2.0),
				1.2 + (index % 3) * 0.8,
				sin(deg_to_rad(index * 40.0)) * (6.0 + (index % 2) * 2.0) + 2.0
			)
			enemies.append(enemy)
	elif current_wave == 3:
		wave_total = 10
		for index in range(wave_total):
			var enemy = _spawn_enemy(
				"goblin_archer" if index % 4 == 3 else ("goblin_warrior" if index % 3 == 0 else "goblin_melee"),
				index
			)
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
		world_label.text = "%s - %s" % [tr("UI_TEMPLE_RITUAL_PYRAMID"), tr("UI_WAVE_NUMBER") % current_wave]
	if status_label != null:
		status_label.text = tr("UI_WAVE_ENEMIES_COUNT") % [current_wave, wave_total]
	if objective_label != null:
		objective_label.text = tr("UI_TEMPLE_HOLD_WAVE") % [current_wave, _get_total_waves_for_mission()]
	if current_wave < _get_total_waves_for_mission():
		_spawn_wave_anchors()

func _spawn_ritual_boss() -> void:
	if not _simulates_enemies():
		return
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
	boss.set_meta("network_kind", "ritual_boss")
	boss.set_meta("defeated_by_player", false)
	boss.set_meta("fell", false)

	game_visuals.add_boss_model(boss, Color(0.2, 0.7, 0.95), 1.3, 3.2, true)
	add_child(boss)
	boss_enemy = boss
	enemies.append(boss)
	
	if world_label != null:
		world_label.text = "%s - %s" % [tr("UI_TEMPLE_RITUAL_PYRAMID"), tr("UI_TEMPLE_SUMMONING")]
	if status_label != null:
		status_label.text = tr("UI_TEMPLE_FINAL_SUMMON_STATUS")
	if objective_label != null:
		objective_label.text = tr("UI_TEMPLE_FINAL_BOSS_OBJECTIVE")
