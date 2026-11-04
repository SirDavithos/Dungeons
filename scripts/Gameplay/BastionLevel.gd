extends "res://scripts/Gameplay/Game.gd"

func _ready() -> void:
	current_mission_id = "bastion"
	current_mission_name = "La caída del bastión"
	super._ready()

func _start_wave() -> void:
	if not _simulates_enemies():
		return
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
		var enemy = _spawn_enemy("goblin_warrior" if is_brute else "goblin_melee", index)
		enemies.append(enemy)
	if world_label != null:
		world_label.text = "%s - %s" % [tr("UI_MISSION_BASTION"), tr("UI_WAVE_NUMBER") % current_wave]
	if status_label != null:
		status_label.text = tr("UI_WAVE_ENEMIES_COUNT") % [current_wave, wave_total]
	if objective_label != null:
		objective_label.text = tr("UI_MISSION_WAVE_PROGRESS") % [
			tr("UI_MISSION_BASTION"),
			current_wave,
			TOTAL_WAVES,
		]
