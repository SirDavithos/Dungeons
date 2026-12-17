class_name GameVisuals
extends RefCounted

const ATTACK_COLOR: Color = Color(1.0, 0.18, 0.08)
const EquipmentVisualsScene = preload("res://scenes/Gameplay/Actors/EquipmentVisuals.tscn")
const EquipmentPieceScene = preload("res://scenes/Gameplay/Actors/EquipmentPiece.tscn")
const EquipmentAnchorScene = preload("res://scenes/Gameplay/Actors/EquipmentAnchor.tscn")
const AttackColorCubeScene = preload("res://scenes/Gameplay/Actors/AttackColorCube.tscn")

func update_player_equipment_visuals(character: CharacterBody3D, equipped: Dictionary) -> void:
	var root = character.get_node_or_null("EquipmentVisuals") as Node3D
	if root == null:
		root = EquipmentVisualsScene.instantiate()
		character.add_child(root)
	else:
		for child in root.get_children():
			child.free()
	var body_mesh = character.get_node_or_null("BodyMesh") as MeshInstance3D
	root.scale = body_mesh.scale if body_mesh != null else Vector3.ONE

	var head_item := equipped.get("head") as ItemInstance
	if head_item != null:
		var helmet_mesh = CylinderMesh.new()
		helmet_mesh.top_radius = 0.0
		helmet_mesh.bottom_radius = 0.5
		helmet_mesh.height = 1.0
		_add_equipment_mesh(root, "HelmetVisual", helmet_mesh, head_item.get_icon_color(), Vector3(0.0, 0.82, 0.0), Vector3(0.62, 0.48, 0.62))
	var body_item := equipped.get("body") as ItemInstance
	if body_item != null:
		_add_equipment_mesh(root, "ChestArmorVisual", BoxMesh.new(), body_item.get_icon_color(), Vector3(0.0, 0.05, 0.0), Vector3(0.78, 0.62, 0.5))
	var arms_item := equipped.get("arms") as ItemInstance
	if arms_item != null:
		for side in [-1.0, 1.0]:
			_add_equipment_mesh(root, "ArmArmorVisual", CylinderMesh.new(), arms_item.get_icon_color(), Vector3(side * 0.48, 0.0, 0.0), Vector3(0.32, 0.82, 0.32))
	var legs_item := equipped.get("boots") as ItemInstance
	if legs_item == null:
		legs_item = equipped.get("legs") as ItemInstance
	if legs_item != null:
		for side in [-1.0, 1.0]:
			_add_equipment_mesh(root, "LegArmorVisual", CylinderMesh.new(), legs_item.get_icon_color(), Vector3(side * 0.22, -0.62, 0.0), Vector3(0.4, 0.78, 0.4))
	var necklace := equipped.get("necklace") as ItemInstance
	if necklace != null:
		var necklace_mesh = TorusMesh.new()
		necklace_mesh.inner_radius = 0.78
		necklace_mesh.outer_radius = 1.0
		_add_equipment_mesh(root, "NecklaceVisual", necklace_mesh, necklace.get_icon_color(), Vector3(0.0, 0.43, 0.0), Vector3(0.34, 0.34, 0.2))
	for ring_slot in ["ring_1", "ring_2"]:
		var ring := equipped.get(ring_slot) as ItemInstance
		if ring != null:
			var side = -1.0 if ring_slot == "ring_1" else 1.0
			_add_equipment_mesh(root, "RingVisual", SphereMesh.new(), ring.get_icon_color(), Vector3(side * 0.48, -0.4, -0.08), Vector3(0.12, 0.12, 0.12))

	var weapon_index := 0
	var drawn_items: Array = []
	for slot_name in equipped:
		var item := equipped[slot_name] as ItemInstance
		if item == null or item.get_item_type() not in ["weapon", "shield"] or drawn_items.has(item):
			continue
		drawn_items.append(item)
		var side = -1.0 if str(slot_name).begins_with("weapon_1") else 1.0
		_add_weapon_visual(root, item, side, weapon_index)
		weapon_index += 1

	var consumables: Array[ItemInstance] = []
	for slot_name in equipped:
		var pouch := equipped[slot_name] as ItemInstance
		if pouch == null or not pouch.is_pouch() or pouch.contained_item == null:
			continue
		if not consumables.has(pouch.contained_item):
			consumables.append(pouch.contained_item)
	for index in range(consumables.size()):
		var angle = TAU * float(index) / float(maxi(1, consumables.size()))
		var position = Vector3(sin(angle) * 0.42, -0.34, cos(angle) * 0.34)
		_add_consumable_visual(root, consumables[index], position)

func _add_weapon_visual(root: Node3D, item: ItemInstance, side: float, visual_index: int) -> void:
	var color := item.get_icon_color()
	var anchor = EquipmentAnchorScene.instantiate()
	anchor.name = "EquippedWeapon_%d" % visual_index
	anchor.position = Vector3(side * 0.52, -0.02, -0.08)
	root.add_child(anchor)
	if item.get_item_type() == "shield":
		_add_equipment_mesh(anchor, "ShieldVisual", BoxMesh.new(), color, Vector3.ZERO, Vector3(0.42, 0.58, 0.12))
	elif item.get_attack_mode() == "bow":
		_add_equipment_mesh(anchor, "BowGripVisual", CylinderMesh.new(), color, Vector3(0.0, 0.0, 0.0), Vector3(0.12, 1.0, 0.12))
		_add_equipment_mesh(anchor, "BowTopLimbVisual", BoxMesh.new(), color, Vector3(0.1, 0.38, 0.0), Vector3(0.2, 0.12, 0.06))
		_add_equipment_mesh(anchor, "BowBottomLimbVisual", BoxMesh.new(), color, Vector3(0.1, -0.38, 0.0), Vector3(0.2, 0.12, 0.06))
	elif item.get_attack_mode() == "arcane_focus":
		_add_equipment_mesh(anchor, "FocusStaffVisual", CylinderMesh.new(), color, Vector3.ZERO, Vector3(0.16, 1.3, 0.16))
	else:
		var blade_height = 1.1 if item.get_occupied_slots() > 1 else 0.72
		_add_equipment_mesh(anchor, "WeaponHandleVisual", CylinderMesh.new(), Color(0.28, 0.2, 0.14), Vector3(0.0, -0.27, 0.0), Vector3(0.14, 0.42, 0.14))
		_add_equipment_mesh(anchor, "WeaponHeadVisual", BoxMesh.new(), color, Vector3(0.0, 0.24, 0.0), Vector3(0.22, blade_height, 0.08))

func _add_consumable_visual(root: Node3D, item: ItemInstance, position: Vector3) -> void:
	var item_type := item.get_item_type()
	if item_type == "bandage":
		_add_equipment_mesh(root, "BandageVisual", CylinderMesh.new(), Color(0.2, 0.82, 0.32), position, Vector3(0.22, 0.3, 0.22))
	elif item_type == "potion":
		var effect := item.get_effect()
		var color := Color(0.95, 0.76, 0.12)
		if effect != null and effect.heal > 0.0:
			color = Color(0.9, 0.16, 0.12)
		elif effect != null and effect.mana > 0.0:
			color = Color(0.16, 0.42, 0.95)
		elif effect != null and effect.energy > 0.0:
			color = Color(0.95, 0.72, 0.16)
		_add_equipment_mesh(root, "PotionVisual", SphereMesh.new(), color, position, Vector3(0.24, 0.24, 0.24))
	else:
		_add_equipment_mesh(root, "ScrollVisual", CylinderMesh.new(), Color(0.8, 0.68, 0.43), position, Vector3(0.15, 0.34, 0.15))

func _add_equipment_mesh(root: Node3D, mesh_name: String, mesh_resource: PrimitiveMesh, color: Color, position: Vector3, mesh_scale: Vector3) -> void:
	var mesh = EquipmentPieceScene.instantiate()
	mesh.name = mesh_name
	mesh.mesh = mesh_resource
	mesh.position = position
	mesh.scale = mesh_scale
	_set_mesh_color(mesh, color)
	root.add_child(mesh)

func set_body_color(character: CharacterBody3D, color: Color) -> void:
	var body_mesh = character.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh == null or not body_mesh.material_override is StandardMaterial3D:
		return
	var material = body_mesh.material_override as StandardMaterial3D
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color

func update_weapon_visual(weapon_cube: MeshInstance3D, weapon: ItemInstance, cooldown: float) -> void:
	if weapon_cube == null:
		return
	weapon_cube.visible = weapon != null
	if weapon == null:
		return
	var color := weapon.get_icon_color()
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
		cube = AttackColorCubeScene.instantiate()
		cube.position = Vector3(0.58, 0.0, -0.3)
		character.add_child(cube)
		character.set_meta("attack_color_base", base_color)
	var color = base_color
	var attack_cooldown = float(character.get_meta("attack_cooldown")) if character.has_meta("attack_cooldown") else 0.0
	if attack_cooldown > 0.0:
		color = ATTACK_COLOR
	_set_mesh_color(cube, color)

func set_enemy_color(enemy: CharacterBody3D, color: Color) -> void:
	set_body_color(enemy, color)

## Estado visual por frame del jugador local: color según parry/bloqueo/guardia
## rota y cubo del arma según cooldown. Lo invoca `Game` en su `_process`.
func update_player_visual_state(game: Node3D) -> void:
	var player := game.get("player") as CharacterBody3D
	if player == null:
		return
	var base_color = Color(0.2, 0.7, 1.0)
	var character_data: Dictionary = game.call("_get_selected_character_data")
	if not character_data.is_empty() and character_data.has("color"):
		base_color = character_data["color"]
	var target_color = base_color
	if float(game.get("player_parry_timer")) > 0.0:
		target_color = base_color.lightened(0.25)
	elif bool(game.get("player_blocking")) and not bool(game.get("player_guard_broken")):
		target_color = base_color.darkened(0.35)
	if bool(player.get_meta("mage_shield_active", false)):
		target_color = Color(0.55, 0.75, 1.0)
	if bool(game.get("player_guard_broken")):
		target_color = Color(1.0, 0.18, 0.12)
	for child in player.get_children():
		if child is MeshInstance3D:
			var mesh = child as MeshInstance3D
			if mesh.name == "WeaponColorCube":
				continue
			if mesh.material_override is StandardMaterial3D:
				var material = mesh.material_override as StandardMaterial3D
				material.albedo_color = target_color
				material.emission_enabled = true
				material.emission = target_color
	update_player_weapon_visual(game)

## Cubo de color del arma activa del jugador (rojo durante el cooldown).
func update_player_weapon_visual(game: Node3D) -> void:
	var player := game.get("player") as CharacterBody3D
	if player == null:
		return
	var weapon_cube = player.get_node_or_null("WeaponColorCube") as MeshInstance3D
	if weapon_cube == null:
		return
	var active_weapon := game.call("_get_active_weapon") as ItemInstance
	weapon_cube.visible = active_weapon != null
	if active_weapon == null:
		return
	var weapon_color := active_weapon.get_icon_color()
	if float(game.get("player_attack_cooldown")) > 0.0:
		weapon_color = Color(1.0, 0.18, 0.08)
	var material = weapon_cube.material_override as StandardMaterial3D
	if material == null:
		material = StandardMaterial3D.new()
		weapon_cube.material_override = material
	material.albedo_color = weapon_color
	material.emission_enabled = true
	material.emission = weapon_color

## Barra de salud de un aliado: en el suelo muestra el sangrado restante.
func update_ally_health_bar(game: Node3D, ally: CharacterBody3D) -> void:
	if ally == null or not is_instance_valid(ally):
		return
	var root := ally.get_node_or_null("HealthBar") as Node3D
	var fill := ally.get_node_or_null("HealthBar/Fill") as MeshInstance3D
	if root == null or fill == null:
		return
	var current_health = float(ally.get_meta("health", 100.0))
	var max_health = float(ally.get_meta("max_health", 100.0))
	if ally.get_meta("downed", false) and not ally.get_meta("dead", false):
		current_health = float(ally.get_meta("bleed_health", PartyLifecycle.PARTY_MEMBER_BLEED_HEALTH))
		max_health = PartyLifecycle.PARTY_MEMBER_BLEED_HEALTH
	var ratio = clamp(current_health / maxf(1.0, max_health), 0.0, 1.0)
	fill.scale.x = ratio
	var fill_material = fill.material_override as StandardMaterial3D
	if fill_material != null:
		fill_material.albedo_color = Color(0.15, 0.85, 0.35, 1.0) if ratio > 0.4 else Color(0.9, 0.6, 0.2, 1.0)

	if root.is_inside_tree():
		var player := game.get("player") as CharacterBody3D
		root.look_at(player.global_position + Vector3(0.0, 1.5, 0.0), Vector3.UP)
		root.rotation_degrees.x = 0.0
		root.rotation_degrees.y = root.rotation_degrees.y + 180.0

## Sector plano en el suelo que muestra el cono melee al golpear: flash breve
## al atacar, coloreado por bando. El sector se construye alrededor de +Z y la
## instancia se orienta con `rotation.y = atan2(dir.x, dir.z)`.
func show_attack_arc(game: Node3D, source: CharacterBody3D, direction: Vector3, attack_range: float, attack_arc_degrees: float) -> void:
	if source == null or not is_instance_valid(source) or attack_range <= 0.0 or attack_arc_degrees <= 0.0:
		return
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		flat = -source.global_transform.basis.z
		flat.y = 0.0
	if flat.length_squared() < 0.0001:
		return
	flat = flat.normalized()
	var is_friendly: bool = source.get_meta("ally", false)
	var color := Color(0.35, 0.85, 1.0, 0.5) if is_friendly else Color(1.0, 0.3, 0.22, 0.5)
	if source.get_meta("boss", false):
		color = Color(1.0, 0.45, 0.15, 0.62)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = _make_sector_mesh(attack_range, attack_arc_degrees)
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	material.no_depth_test = false
	mesh_instance.material_override = material
	game.add_child(mesh_instance)
	mesh_instance.global_position = Vector3(source.global_position.x, _ground_y_at(game, source), source.global_position.z)
	mesh_instance.rotation.y = atan2(flat.x, flat.z)
	var tween := game.create_tween()
	tween.tween_interval(0.08)
	tween.tween_property(material, "albedo_color", Color(color.r, color.g, color.b, 0.0), 0.14)
	tween.tween_callback(func() -> void:
		if is_instance_valid(mesh_instance):
			mesh_instance.queue_free()
	)

## Altura del suelo bajo el actor: un raycast hacia abajo evita que el sector
## quede enterrado bajo plataformas o sobre terreno elevado.
func _ground_y_at(game: Node3D, source: CharacterBody3D) -> float:
	var origin := source.global_position
	var world := game.get_world_3d()
	if world == null:
		return maxf(0.06, origin.y - 0.74)
	var space_state := world.direct_space_state
	if space_state == null:
		return maxf(0.06, origin.y - 0.74)
	var query := PhysicsRayQueryParameters3D.create(origin + Vector3(0, 0.5, 0), origin + Vector3(0, -4.0, 0))
	query.exclude = [source.get_rid()]
	var hit := space_state.intersect_ray(query)
	if hit.has("position"):
		return float((hit["position"] as Vector3).y) + 0.06
	return maxf(0.06, origin.y - 0.74)

func _make_sector_mesh(radius: float, arc_degrees: float) -> ArrayMesh:
	var half_arc := deg_to_rad(arc_degrees) * 0.5
	var segments := maxi(6, int(ceil(arc_degrees / 10.0)))
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in range(segments):
		var a0 := -half_arc + (2.0 * half_arc) * float(i) / float(segments)
		var a1 := -half_arc + (2.0 * half_arc) * float(i + 1) / float(segments)
		vertices.append(Vector3.ZERO)
		vertices.append(Vector3(sin(a0) * radius, 0.0, cos(a0) * radius))
		vertices.append(Vector3(sin(a1) * radius, 0.0, cos(a1) * radius))
		for _v in range(3):
			normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _set_mesh_color(mesh: MeshInstance3D, color: Color, emissive: bool = false) -> void:
	var material = mesh.material_override as StandardMaterial3D
	if material == null:
		material = StandardMaterial3D.new()
		mesh.material_override = material
	material.albedo_color = color
	material.emission_enabled = emissive
	if emissive:
		material.emission = color * 0.25
