class_name MissionFlow
extends RefCounted

const CampaignRouterSystem = preload("res://scripts/Campaign/CampaignRouter.gd")
const CampaignCatalogSystem = preload("res://scripts/Campaign/CampaignCatalog.gd")
const CurrencySystem = preload("res://scripts/Systems/CurrencySystem.gd")

var game: Node

func setup(game_owner: Node) -> void:
	game = game_owner

func update_objective() -> void:
	if bool(game.get("victory")) or bool(game.get("defeat")) or bool(game.get("boss_defeated")):
		return
	var current_mission_id = str(game.get("current_mission_id"))
	var status_label = game.get("status_label") as Label
	var objective_label = game.get("objective_label") as Label
	var world_label = game.get("world_label") as Label3D
	if current_mission_id == "gharok":
		_update_gharok_objective(status_label, objective_label, world_label)
		var player = game.get("player") as CharacterBody3D
		if player != null and not bool(game.get("goal_reached")):
			return
		if bool(game.get("goal_reached")) and game.get("boss_enemy") == null:
			spawn_final_boss()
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
	if player == null:
		return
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

func check_mission_end() -> void:
	if bool(game.get("victory")) or bool(game.get("defeat")) or bool(game.get("wave_transition_active")):
		return

	var current_mission_id := str(game.get("current_mission_id"))
	var world_label := game.get("world_label") as Label3D
	var status_label := game.get("status_label") as Label
	var boss_enemy := game.get("boss_enemy") as CharacterBody3D

	# Regla exclusiva para las Minas de Gharok
	if current_mission_id == "gharok":
		var boss_down := bool(game.get("boss_defeated"))
		if not boss_down and boss_enemy != null and is_instance_valid(boss_enemy):
			boss_down = (
				not boss_enemy.get_meta("alive", false)
				and (boss_enemy.get_meta("defeated_by_player", false) or boss_enemy.get_meta("fell", false))
			)
		if bool(game.get("goal_reached")) and boss_down:
			game.set("victory", true)
			world_label.text = tr("UI_MISSION_COMPLETED")
			status_label.text = tr("UI_MISSION_COMPLETED")
			result_message("Misión completada")
		return

	# Regla para la Pirámide del Ritual en su oleada final (Jefe)
	if current_mission_id == "temple" and int(game.get("current_wave")) >= int(game.call("_get_total_waves_for_mission")):
		if boss_enemy != null and is_instance_valid(boss_enemy):
			if not boss_enemy.get_meta("alive", false) or boss_enemy.position.y < -10.0:
				game.set("victory", true)
				world_label.text = tr("UI_MISSION_COMPLETED")
				status_label.text = tr("UI_MISSION_COMPLETED")
				result_message("Misión completada")
			return
		return

	# --- SISTEMA ESTÁNDAR DE OLEADAS ---

	# NUEVA PROTECCIÓN: Si estamos en el templo pero el ritual NO ha iniciado,
	# bloqueamos el avance automático de oleadas de la clase base.
	if current_mission_id == "temple" and not bool(game.get("temple_ritual_started")):
		return

	var alive_enemies = 0
	for enemy in game.get("enemies") as Array:
		if enemy != null and is_instance_valid(enemy) and enemy.get_meta("alive", false):
			alive_enemies += 1

	if alive_enemies == 0 and int(game.get("wave_kills")) >= int(game.get("wave_total")):
		if int(game.get("current_wave")) >= int(game.call("_get_total_waves_for_mission")):
			if current_mission_id != "temple":
				game.set("victory", true)
				world_label.text = tr("UI_MISSION_COMPLETED")
				status_label.text = tr("UI_MISSION_COMPLETED")
				result_message("Misión completada")
			return

		game.set("wave_transition_active", true)
		game.set("wave_transition_timer", 2.2)
		world_label.text = tr("UI_WAVE_COMPLETED") % int(game.get("current_wave"))
		status_label.text = tr("UI_PREPARING_NEXT_WAVE")
		return

func end_mission_in_defeat() -> void:
	if bool(game.get("defeat")):
		return
	game.set("defeat", true)
	var world_label := game.get("world_label") as Label3D
	var status_label := game.get("status_label") as Label
	world_label.text = tr("UI_MISSION_FAILED")
	status_label.text = tr("UI_DEFEAT")
	result_message("Misión fallida")

func spawn_final_boss() -> void:
	if bool(game.get("boss_defeated")):
		return
	var enemy_system = game.get("enemy_system")
	if enemy_system != null:
		enemy_system.call("spawn_final_boss")

# Marca al jefe como derrotado de forma persistente. Así no se vuelve a invocar
# aunque su nodo se oculte, caiga al vacío o lo mate un aliado.
func mark_boss_defeated(boss: CharacterBody3D) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	if not boss.get_meta("boss", false):
		return
	game.set("boss_enemy", boss)
	game.set("boss_defeated", true)
	game.set("boss_spawner_active", true)
	boss.set_meta("alive", false)
	boss.set_meta("defeated_by_player", true)
	boss.visible = false
	check_mission_end()

func result_message(result: String) -> void:
	var gameplay_hud = game.get("gameplay_hud")
	if gameplay_hud != null:
		gameplay_hud.call("show_result", result)
	if bool(game.get("victory")):
		grant_campaign_reward()

## Solo paga cuando la victoria cierra la campaña habiendo jugado todas sus
## misiones en orden. Repetir niveles sueltos no completa el contador.
func grant_campaign_reward() -> void:
	var game_state = game.get_node_or_null("/root/GameState")
	if game_state == null or not bool(game.call("_can_control_session_flow")):
		return
	if not CampaignRouterSystem.record_mission_victory(game_state):
		return
	var campaign := CampaignCatalogSystem.get_campaign(game_state.active_campaign_id)
	if campaign == null or campaign.completion_reward_gold <= 0:
		return
	var manager = game.get_node_or_null("/root/CharacterManager")
	var character = manager.get_character(game_state.selected_character_slot) if manager != null else null
	if character == null:
		return
	CurrencySystem.add_coins(character, "gold", campaign.completion_reward_gold)
	manager.save_now()
