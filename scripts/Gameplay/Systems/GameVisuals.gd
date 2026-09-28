class_name GameVisuals
extends RefCounted

const ATTACK_COLOR: Color = Color(1.0, 0.18, 0.08)

func add_player_visuals(player: CharacterBody3D, color: Color, character_scale: Vector3) -> MeshInstance3D:
	var body_mesh = MeshInstance3D.new()
	body_mesh.name = "BodyMesh"
	var capsule = CapsuleMesh.new()
	capsule.radius = 0.5
	capsule.height = 1.6
	body_mesh.mesh = capsule
	var body_material = StandardMaterial3D.new()
	body_material.albedo_color = color
	body_mesh.material_override = body_material
	body_mesh.scale = character_scale
	player.add_child(body_mesh)
	_add_capsule_collider(player, 0.5, 1.6)
	_add_facing_indicator(player, color)
	var weapon_cube = _create_color_cube("WeaponColorCube", color, Vector3(0.58, 0.0, -0.3))
	player.add_child(weapon_cube)
	return weapon_cube

func add_ally_visuals(ally: CharacterBody3D, color: Color, character_scale: Vector3) -> void:
	var body_mesh = MeshInstance3D.new()
	body_mesh.name = "BodyMesh"
	var capsule = CapsuleMesh.new()
	capsule.radius = 0.48
	capsule.height = 1.6
	body_mesh.mesh = capsule
	var body_material = StandardMaterial3D.new()
	body_material.albedo_color = color
	body_mesh.material_override = body_material
	body_mesh.scale = character_scale
	ally.add_child(body_mesh)
	_add_capsule_collider(ally, 0.48, 1.6)
	_add_facing_indicator(ally, color)
	_add_ally_health_bar(ally)

func add_enemy_visuals(enemy: CharacterBody3D, is_brute: bool, is_blocker: bool) -> void:
	var size = Vector3(1.0, 1.6, 1.0)
	var body_color = Color(0.9, 0.22, 0.22)
	var facing_color = Color(0.9, 0.2, 0.2)
	if is_brute:
		size = Vector3(1.4, 2.2, 1.4)
		body_color = Color(0.7, 0.18, 0.18)
		facing_color = body_color
	if is_blocker:
		size = Vector3(1.2, 1.8, 1.2)
		body_color = Color(0.60, 0.20, 0.90)
		facing_color = body_color
	var body_mesh = MeshInstance3D.new()
	body_mesh.name = "BodyMesh"
	var box = BoxMesh.new()
	box.size = size
	body_mesh.mesh = box
	var body_material = StandardMaterial3D.new()
	body_material.albedo_color = body_color
	body_mesh.material_override = body_material
	enemy.add_child(body_mesh)
	var collider = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = size
	collider.shape = box_shape
	enemy.add_child(collider)
	_add_facing_indicator(enemy, facing_color)

func add_boss_model(boss: CharacterBody3D, color: Color, radius: float, height: float, add_facing: bool = true) -> void:
	var body_mesh = MeshInstance3D.new()
	body_mesh.name = "BodyMesh"
	var capsule = CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	body_mesh.mesh = capsule
	var body_material = StandardMaterial3D.new()
	body_material.albedo_color = color
	body_mesh.material_override = body_material
	boss.add_child(body_mesh)
	_add_capsule_collider(boss, radius, height)
	if add_facing:
		_add_facing_indicator(boss, color)

func set_body_color(character: CharacterBody3D, color: Color) -> void:
	var body_mesh = character.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh == null or not body_mesh.material_override is StandardMaterial3D:
		return
	var material = body_mesh.material_override as StandardMaterial3D
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color

func update_weapon_visual(weapon_cube: MeshInstance3D, weapon: Dictionary, cooldown: float) -> void:
	if weapon_cube == null:
		return
	weapon_cube.visible = not weapon.is_empty()
	if weapon.is_empty():
		return
	var color: Color = weapon.get("icon_color", Color(0.2, 0.7, 1.0))
	if cooldown > 0.0:
		color = ATTACK_COLOR
	_set_mesh_color(weapon_cube, color)

func update_combatant_attack_visual(character: CharacterBody3D) -> void:
	var cube = character.get_node_or_null("AttackColorCube") as MeshInstance3D
	var base_color = Color(0.7, 0.7, 0.7)
	if character.has_meta("attack_color_base"):
		base_color = character.get_meta("attack_color_base")
	if cube == null or not is_instance_valid(cube):
		var body_mesh = character.get_node_or_null("BodyMesh") as MeshInstance3D
		if body_mesh != null and body_mesh.material_override is StandardMaterial3D:
			base_color = (body_mesh.material_override as StandardMaterial3D).albedo_color
		cube = _create_color_cube("AttackColorCube", base_color, Vector3(0.58, 0.0, -0.3))
		character.add_child(cube)
		character.set_meta("attack_color_base", base_color)
	var color = base_color
	var attack_cooldown = float(character.get_meta("attack_cooldown")) if character.has_meta("attack_cooldown") else 0.0
	if attack_cooldown > 0.0:
		color = ATTACK_COLOR
	_set_mesh_color(cube, color)

func add_ally_health_bar(ally: CharacterBody3D) -> void:
	_add_ally_health_bar(ally)

func update_ally_health_bar(ally: CharacterBody3D, look_target: Vector3) -> void:
	var root = ally.get_meta("health_bar_root") as Node3D if ally.has_meta("health_bar_root") else null
	var fill = ally.get_meta("health_bar_fill") as MeshInstance3D if ally.has_meta("health_bar_fill") else null
	if root == null or fill == null:
		return
	var current_health = float(ally.get_meta("health", 100.0))
	var max_health = float(ally.get_meta("max_health", 100.0))
	var ratio = clamp(current_health / max_health, 0.0, 1.0)
	fill.scale.x = ratio
	var fill_material = fill.material_override as StandardMaterial3D
	if fill_material != null:
		fill_material.albedo_color = Color(0.15, 0.85, 0.35, 1.0) if ratio > 0.4 else Color(0.9, 0.6, 0.2, 1.0)
	if root.is_inside_tree():
		root.look_at(look_target, Vector3.UP)
		root.rotation_degrees.x = 0.0
		root.rotation_degrees.y += 180.0

func set_enemy_color(enemy: CharacterBody3D, color: Color) -> void:
	set_body_color(enemy, color)

func _add_capsule_collider(character: CharacterBody3D, radius: float, height: float) -> void:
	var collider = CollisionShape3D.new()
	var capsule_shape = CapsuleShape3D.new()
	capsule_shape.radius = radius
	capsule_shape.height = height
	collider.shape = capsule_shape
	character.add_child(collider)

func _add_facing_indicator(character: CharacterBody3D, color: Color) -> void:
	var root = Node3D.new()
	root.name = "FacingIndicator"
	root.position = Vector3(0.0, 1.8, 0.0)
	var shaft_mesh = MeshInstance3D.new()
	var shaft = CylinderMesh.new()
	shaft.top_radius = 0.04
	shaft.bottom_radius = 0.04
	shaft.height = 1.1
	shaft_mesh.mesh = shaft
	shaft_mesh.rotation_degrees.x = 90.0
	_set_mesh_color(shaft_mesh, color, true)
	root.add_child(shaft_mesh)
	var tip_mesh = MeshInstance3D.new()
	var tip = BoxMesh.new()
	tip.size = Vector3(0.18, 0.18, 0.28)
	tip_mesh.mesh = tip
	tip_mesh.position = Vector3(0.0, 0.0, -0.8)
	_set_mesh_color(tip_mesh, color, true)
	root.add_child(tip_mesh)
	character.add_child(root)

func _add_ally_health_bar(ally: CharacterBody3D) -> void:
	var root = Node3D.new()
	root.name = "HealthBar"
	root.position = Vector3(0.0, 2.05, 0.0)
	var background = MeshInstance3D.new()
	var background_mesh = BoxMesh.new()
	background_mesh.size = Vector3(1.25, 0.14, 0.04)
	background.mesh = background_mesh
	_set_mesh_color(background, Color(0.1, 0.1, 0.1, 0.9))
	root.add_child(background)
	var fill = MeshInstance3D.new()
	var fill_mesh = BoxMesh.new()
	fill_mesh.size = Vector3(1.15, 0.09, 0.03)
	fill.mesh = fill_mesh
	fill.position = Vector3(-0.025, 0.0, 0.02)
	_set_mesh_color(fill, Color(0.2, 0.85, 0.35, 1.0))
	root.add_child(fill)
	ally.add_child(root)
	ally.set_meta("health_bar_root", root)
	ally.set_meta("health_bar_fill", fill)
	update_ally_health_bar(ally, Vector3.ZERO)

func _create_color_cube(cube_name: String, color: Color, cube_position: Vector3) -> MeshInstance3D:
	var cube = MeshInstance3D.new()
	cube.name = cube_name
	var box = BoxMesh.new()
	box.size = Vector3(0.28, 0.28, 0.28)
	cube.mesh = box
	cube.position = cube_position
	_set_mesh_color(cube, color, true)
	return cube

func _set_mesh_color(mesh: MeshInstance3D, color: Color, emissive: bool = false) -> void:
	var material = mesh.material_override as StandardMaterial3D
	if material == null:
		material = StandardMaterial3D.new()
		mesh.material_override = material
	material.albedo_color = color
	material.emission_enabled = emissive
	if emissive:
		material.emission = color * 0.25