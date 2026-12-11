extends SceneTree

class FakeGame:
	extends Node
	var player: CharacterBody3D = null
	var allied_bots: Array = []
	var player_max_health: float = 100.0
	var player_health: float = 80.0
	var player_resource_kind: String = "energy"
	var player_max_energy: float = 100.0
	var player_energy: float = 50.0
	func _get_active_weapon() -> ItemInstance:
		return null

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failures: Array[String] = []
	var hud := (load("res://scenes/Gameplay/HUD/GameplayHUD.tscn") as PackedScene).instantiate()
	var fake := FakeGame.new()
	var player := CharacterBody3D.new()
	player.name = "Player"
	var ally := CharacterBody3D.new()
	ally.name = "Ally"
	ally.set_meta("display_name", "Bruno")
	ally.set_meta("max_health", 90.0)
	ally.set_meta("health", 45.0)
	fake.player = player
	fake.allied_bots = [ally]
	hud.set("game", fake)
	root.add_child(hud)
	root.add_child(player)
	root.add_child(ally)
	await process_frame
	await process_frame

	var panel := hud.get_node_or_null("%PartyPanel") as VBoxContainer
	if panel == null:
		failures.append("HUD sin PartyPanel")
	else:
		hud.call("_refresh_party_hud")
		await process_frame
		if panel.get_child_count() != 2:
			failures.append("PartyPanel con %d filas" % panel.get_child_count())
		else:
			var player_frame := panel.get_child(0)
			var ally_frame := panel.get_child(1)
			if player_frame.name != "PlayerFrame":
				failures.append("primera fila se llama %s" % player_frame.name)
			if not str(ally_frame.name).begins_with("AllyFrame_"):
				failures.append("segunda fila se llama %s" % ally_frame.name)
			for path in ["Header/Face", "Header/NameLabel", "Header/ItemLabel", "HealthBar", "ResourceBar"]:
				if player_frame.get_node_or_null(path) == null:
					failures.append("fila del jugador sin %s" % path)
				if ally_frame.get_node_or_null(path) == null:
					failures.append("fila del aliado sin %s" % path)
			var player_face := player_frame.get_node("Header/Face") as Label
			var ally_face := ally_frame.get_node("Header/Face") as Label
			var player_health := player_frame.get_node("HealthBar") as ProgressBar
			var ally_health := ally_frame.get_node("HealthBar") as ProgressBar
			var ally_name := ally_frame.get_node("Header/NameLabel") as Label
			var player_item := player_frame.get_node("Header/ItemLabel") as Label
			if player_face.text != "◆" or ally_face.text != "◇":
				failures.append("caras %s/%s" % [player_face.text, ally_face.text])
			if player_health.custom_minimum_size.y != 14.0 or ally_health.custom_minimum_size.y != 10.0:
				failures.append("alturas de barra %s/%s" % [player_health.custom_minimum_size.y, ally_health.custom_minimum_size.y])
			if ally_name.text != "Bruno":
				failures.append("nombre del aliado %s" % ally_name.text)
			if player_item.text.is_empty():
				failures.append("fila del jugador sin resumen de objeto")
			print("PARTY_HUD_CHECK player=%s ally=%s ally_health=%s item=%s" % [
				player_frame.name, ally_name.text, str(ally_health.value), player_item.text,
			])
	hud.free()
	fake.free()
	player.free()
	ally.free()

	if failures.is_empty():
		print("PARTY_HUD_OK")
	else:
		for failure in failures:
			printerr(failure)
	quit(0 if failures.is_empty() else 1)
