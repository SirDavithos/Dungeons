class_name FireHazard
extends Area3D

## Hazard de fuego determinista. Mientras un actor está dentro, refresca su
## estado `on_fire`; al salir, el estado sigue activo durante `linger_duration`.
## El daño de cada tick lo resuelve `Game` con la resistencia al fuego.

@export var damage_per_tick: float = 8.0
@export var tick_interval: float = 1.0
@export var linger_duration: float = 4.0
@export var radius: float = 2.2
@export var height: float = 1.8
@export var hazard_color: Color = Color(1.0, 0.35, 0.05, 1.0)
@export var refresh_interval: float = 0.25

var game: Node
var _refresh_timer: float = 0.0
var _collision_shape: CollisionShape3D

func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 0xFFFFFFFF
	if game == null:
		game = _find_game()
	_ensure_collision_shape()
	_create_visual()
	set_physics_process(true)

func setup(game_owner: Node) -> void:
	game = game_owner

func _physics_process(delta: float) -> void:
	if game == null:
		game = _find_game()
	if game == null:
		return
	# En red solo el anfitrión aplica ticks; el cliente recibe la salud autoritativa.
	if game.has_method("simulates_hazards") and not bool(game.call("simulates_hazards")):
		return
	_refresh_timer -= delta
	if _refresh_timer > 0.0:
		return
	_refresh_timer = refresh_interval
	for body in get_overlapping_bodies():
		if body is CharacterBody3D:
			game.call("apply_on_fire", body, damage_per_tick, tick_interval, linger_duration)

func _find_game() -> Node:
	var node := get_parent()
	while node != null:
		if node.has_method("apply_on_fire"):
			return node
		node = node.get_parent()
	return null

func _ensure_collision_shape() -> void:
	for child in get_children():
		if child is CollisionShape3D:
			_collision_shape = child as CollisionShape3D
			break
	if _collision_shape == null:
		_collision_shape = CollisionShape3D.new()
		_collision_shape.name = "FireCollision"
		_collision_shape.shape = CylinderShape3D.new()
		add_child(_collision_shape)
	var cylinder := _collision_shape.shape as CylinderShape3D
	if cylinder != null:
		cylinder.radius = radius
		cylinder.height = height
	_collision_shape.position = Vector3(0.0, height * 0.5, 0.0)

func _create_visual() -> void:
	var visual := get_node_or_null("FireVisual") as MeshInstance3D
	if visual == null:
		# Respaldo para instancias creadas por código; la vía canónica es FireHazard.tscn.
		visual = MeshInstance3D.new()
		visual.name = "FireVisual"
		visual.position = Vector3(0.0, 0.05, 0.0)
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(visual)
	var mesh := visual.mesh as CylinderMesh
	if mesh == null:
		mesh = CylinderMesh.new()
		visual.mesh = mesh
	mesh.top_radius = radius * 0.85
	mesh.bottom_radius = radius
	mesh.height = maxf(0.15, height * 0.08)
	var material := visual.material_override as StandardMaterial3D
	if material == null:
		material = StandardMaterial3D.new()
		visual.material_override = material
	material.albedo_color = Color(hazard_color.r, hazard_color.g, hazard_color.b, 0.55)
	material.emission_enabled = true
	material.emission = hazard_color
	material.emission_energy_multiplier = 1.8
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
