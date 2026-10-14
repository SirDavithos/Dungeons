class_name GameHealthOrbs
extends RefCounted

var host: Node3D
var player: CharacterBody3D
var allied_bots: Array[CharacterBody3D]
var orbs: Array = []

func setup(owner: Node3D, controlled_player: CharacterBody3D, allies: Array[CharacterBody3D]) -> void:
	host = owner
	player = controlled_player
	allied_bots = allies

func spawn(orb_position: Vector3, heal_amount: int = 40) -> void:
	var orb = RigidBody3D.new()
	orb.name = "HealOrb"
	orb.position = orb_position
	orb.gravity_scale = 1.0
	orb.freeze = false
	orb.can_sleep = false
	orb.set_meta("heal_amount", heal_amount)
	orb.set_meta("active", true)

	var mesh = MeshInstance3D.new()
	var cube = BoxMesh.new()
	cube.size = Vector3(0.8, 0.8, 0.8)
	mesh.mesh = cube
	var orb_material = StandardMaterial3D.new()
	orb_material.albedo_color = Color(0.2, 0.65, 0.95)
	orb_material.emission_enabled = true
	orb_material.emission = Color(0.2, 0.65, 0.95)
	mesh.material_override = orb_material
	orb.add_child(mesh)

	var shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(0.8, 0.8, 0.8)
	shape.shape = box_shape
	orb.add_child(shape)
	host.add_child(orb)
	orbs.append({"node": orb, "amount": heal_amount, "active": true})

func process_pickups() -> void:
	if orbs.is_empty() or player == null:
		return
	for orb_data in orbs:
		if orb_data == null or not orb_data.get("active", false):
			continue
		var orb = orb_data.get("node", null)
		if orb == null or not is_instance_valid(orb):
			continue
		var heal_amount = int(orb_data.get("amount", 40))
		var targets: Array = [player] + allied_bots
		for target in targets:
			if target == null or not is_instance_valid(target):
				continue
			if not target.get_meta("alive", false) or target.get_meta("downed", false) or target.get_meta("dead", false):
				continue
			if target.global_position.distance_to(orb.global_position) > 1.6:
				continue
			var is_player: bool = target == player
			var max_health = float(host.get("player_max_health")) if is_player else float(target.get_meta("max_health", 100.0))
			var current_health = float(host.get("player_health")) if is_player else float(target.get_meta("health", max_health))
			if current_health >= max_health:
				continue
			var next_health = min(max_health, current_health + heal_amount)
			target.set_meta("health", next_health)
			if is_player:
				host.set("player_health", next_health)
			orb.queue_free()
			orb_data["active"] = false
			break
