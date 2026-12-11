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
