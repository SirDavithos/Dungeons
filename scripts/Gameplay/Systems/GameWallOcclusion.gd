class_name GameWallOcclusion
extends RefCounted

var host: Node3D
var player: CharacterBody3D
var enemies: Array[CharacterBody3D]
var camera: Camera3D
var wall_targets: Array = []
var wall_base_alpha: Dictionary = {}

func setup(owner: Node3D, active_camera: Camera3D, controlled_player: CharacterBody3D, active_enemies: Array[CharacterBody3D]) -> void:
	host = owner
	camera = active_camera
	player = controlled_player
	enemies = active_enemies

func register_walls() -> void:
	wall_targets.clear()
	wall_base_alpha.clear()
	for child in host.get_children():
		if child is CSGBox3D and child.name != "Floor" and child.name != "Flag":
			wall_targets.append(child)
			var material: StandardMaterial3D = StandardMaterial3D.new()
			if child.material is StandardMaterial3D:
				material = child.material
			child.material = material
			wall_base_alpha[child] = float(material.albedo_color.a)
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color.a = clamp(material.albedo_color.a, 0.2, 1.0)
			if child.name.begins_with("Gharok"):
				wall_base_alpha[child] = 0.95

func update_occlusion() -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	if camera == null or not is_instance_valid(camera) or not camera.is_inside_tree():
		return
	var world := host.get_world_3d()
	if world == null:
		return
	var space_state := world.direct_space_state
	if space_state == null:
		return
	var camera_position = camera.global_position
	var player_position = player.global_position
	for wall in wall_targets:
		if wall == null or not is_instance_valid(wall):
			continue
		var wall_material = wall.material
		if wall_material == null or not wall_material is StandardMaterial3D:
			continue
		var wall_center = wall.global_position
		var query = PhysicsRayQueryParameters3D.create(camera_position, wall_center)
		var excluded_rids: Array = []
		if player.has_method("get_rid"):
			excluded_rids.append(player.get_rid())
		for enemy in enemies:
			if enemy != null and is_instance_valid(enemy) and enemy.has_method("get_rid"):
				excluded_rids.append(enemy.get_rid())
		query.exclude = excluded_rids
		var result = space_state.intersect_ray(query)
		var hit_collider = result.get("collider", null)
		var should_fade = hit_collider != null and (hit_collider == wall or hit_collider == wall.get_parent())
		var target_alpha = wall_base_alpha.get(wall, 1.0)
		if should_fade:
			target_alpha = 0.25
		if wall_center.distance_to(player_position) < 8.0:
			target_alpha = 0.9
		wall_material.albedo_color.a = lerp(wall_material.albedo_color.a, target_alpha, 0.12)
