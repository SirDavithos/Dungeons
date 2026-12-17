class_name PlayerCombat
extends RefCounted

const ProjectileScene = preload("res://scenes/Gameplay/Combat/Projectile.tscn")
const HitIndicatorScene = preload("res://scenes/Gameplay/HUD/HitIndicator.tscn")
const ATTACK_NOISE_RADIUS: float = 12.0

var game: Node3D

func setup(owner: Node3D) -> void:
	game = owner

## Cuerpos que un golpe melee puede alcanzar: enemigos vivos y aliados (bots,
## jugadores remotos y el jugador local). El atacante nunca se incluye.
func party_actors(source: CharacterBody3D) -> Array[CharacterBody3D]:
	var actors: Array[CharacterBody3D] = []
	var candidates: Array = []
	candidates.append_array(game.get("enemies"))
	candidates.append_array(game.get("allied_bots"))
	var remote_players: Dictionary = game.get("remote_players")
	candidates.append_array(remote_players.values())
	var player := game.get("player") as CharacterBody3D
	if player != null:
		candidates.append(player)
	for candidate in candidates:
		var actor := candidate as CharacterBody3D
		if actor == null or actor == source or not is_instance_valid(actor) or not actor.is_inside_tree():
			continue
		if actor.get_meta("downed", false) or actor.get_meta("dead", false):
			continue
		if not actor.get_meta("alive", false) and not actor.get_meta("ally", false):
			continue
		actors.append(actor)
	return actors

## Cono del golpe: el alcance es 3D (la altura también cuenta) y el ángulo se
## mide en horizontal, como la cara del objetivo.
func is_in_melee_cone(origin: Vector3, target: Vector3, aim_direction: Vector3, attack_range: float, attack_arc: float) -> bool:
	if origin.distance_to(target) > attack_range:
		return false
	var to_target := target - origin
	to_target.y = 0.0
	var distance := to_target.length()
	if distance < 0.05:
		return true
	return aim_direction.angle_to(to_target / distance) <= deg_to_rad(attack_arc) * 0.5

## Cuerpos alcanzados por el cono, del más cercano al más lejano y limitados
## por `max_targets`. No aplica daño: el cliente solo predice el mensaje.
func melee_targets(source: CharacterBody3D, aim_direction: Vector3, attack_range: float, attack_arc: float, max_targets: int) -> Array[CharacterBody3D]:
	var origin := source.global_position
	var hits: Array[CharacterBody3D] = []
	for actor in party_actors(source):
		if is_in_melee_cone(origin, actor.global_position, aim_direction, attack_range, attack_arc):
			hits.append(actor)
	hits.sort_custom(func(a: CharacterBody3D, b: CharacterBody3D) -> bool:
		return origin.distance_squared_to(a.global_position) < origin.distance_squared_to(b.global_position)
	)
	if max_targets > 0 and hits.size() > max_targets:
		hits.resize(max_targets)
	return hits

## Aplica el golpe a todo lo que alcance el cono. Los aliados reciben fuego
## amigo: es el castigo por mal posicionamiento, no un objetivo elegido.
func apply_melee_swing(source: CharacterBody3D, aim_direction: Vector3, damage: float, damage_type_id: String, attack_range: float, attack_arc: float, max_targets: int) -> Array[CharacterBody3D]:
	_show_attack_arc(source, aim_direction, attack_range, attack_arc)
	var hits := melee_targets(source, aim_direction, attack_range, attack_arc, max_targets)
	for target in hits:
		var direction := relative_hit_direction(source, target)
		if target.get_meta("ally", false):
			apply_friendly_fire(source, target, damage * damage_multiplier_for_direction(direction), damage_type_id, direction, false)
			continue
		var final_damage := maxf(0.0, float(game.call("_apply_player_damage_to_enemy", target, damage, damage_type_id, direction, false, source)))
		show_hit_indicator(target, direction, final_damage)
		if bool(game.call("_is_network_game")) and bool(game.call("_is_network_server")):
			game.call("_broadcast_attack_visual", int(game.call("_ensure_network_enemy_id", target)), direction, final_damage)
		if final_damage > 0.0 and float(target.get_meta("health", 12.0)) <= 0.0:
			game.call("_kill_enemy", target, true)
	return hits

func execute_push(source: CharacterBody3D, aim_direction: Vector3, settings: Dictionary) -> void:
	if source == null or not is_instance_valid(source) or not bool(game.call("_simulates_enemies")):
		return
	var affected := 0
	var rescued := 0
	var enemies: Array = game.get("enemies")
	var targets: Array = enemies.duplicate()
	var boss_enemy := game.get("boss_enemy") as CharacterBody3D
	if boss_enemy != null and is_instance_valid(boss_enemy) and not targets.has(boss_enemy):
		targets.append(boss_enemy)
	var enemy_system = game.get("enemy_system")
	for enemy in targets:
		if enemy == null or not is_instance_valid(enemy) or not bool(enemy.get_meta("alive", false)):
			continue
		if not is_in_melee_cone(
			source.global_position,
			enemy.global_position,
			aim_direction,
			float(settings["range"]),
			float(settings["arc"])
		):
			continue
		var was_pouncing := not str(enemy.get_meta("pounce_state", "")).is_empty()
		var knockback_direction: Vector3 = enemy.global_position - source.global_position
		knockback_direction.y = 0.0
		enemy_system.call("apply_push", enemy, knockback_direction, float(settings["knockback"]), float(settings["stagger"]))
		affected += 1
		if was_pouncing:
			rescued += 1
	var status_label := game.get("status_label") as Label
	if status_label == null:
		return
	if rescued > 0:
		status_label.text = tr("UI_WOLF_RESCUED")
	elif affected > 0:
		status_label.text = tr("UI_PUSH_USED") % affected
	else:
		status_label.text = tr("UI_PUSH_MISS")

## Dirección desde la que llega el golpe, medida contra la cara de quien lo
## recibe: "Trasero" es un golpe por la espalda. No sirve la cara del atacante,
## porque el ratón la fija en el objetivo y todo saldría frontal.
func relative_hit_direction(attacker: CharacterBody3D, target: CharacterBody3D) -> String:
	if attacker == null or target == null:
		return "Frontal"
	var to_attacker := attacker.global_position - target.global_position
	to_attacker.y = 0.0
	if to_attacker.length_squared() < 0.0001:
		return "Frontal"
	var forward := -target.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return "Frontal"
	var dot := forward.normalized().dot(to_attacker.normalized())
	if dot > 0.35:
		return "Frontal"
	if dot < -0.25:
		return "Trasero"
	return "Lateral"

func damage_multiplier_for_direction(direction_name: String) -> float:
	match direction_name:
		"Frontal":
			return 1.0
		"Lateral":
			return 1.2
		"Trasero":
			return 1.6
		_:
			return 1.0

func show_hit_indicator(enemy: CharacterBody3D, direction_name: String, damage: float) -> void:
	var hit_indicator := game.get("hit_indicator") as Label3D
	if hit_indicator == null:
		hit_indicator = HitIndicatorScene.instantiate() as Label3D
		game.add_child(hit_indicator)
		game.set("hit_indicator", hit_indicator)
	hit_indicator.text = tr(str(game.call("_hit_direction_key", direction_name))) + " x%.1f" % damage
	hit_indicator.global_position = enemy.global_position + Vector3(0.0, 2.0, 0.0)
	hit_indicator.modulate = Color(1.0, 0.85, 0.2, 1.0)
	hit_indicator.visible = true
	var indicator := hit_indicator
	var tween := game.create_tween()
	tween.tween_property(hit_indicator, "position:y", 3.4, 0.7)
	tween.tween_callback(func():
		indicator.visible = false
	)

func perform_push() -> void:
	var player := game.get("player") as CharacterBody3D
	if float(game.get("player_push_cooldown")) > 0.0 or bool(game.get("victory")) or bool(game.get("defeat")):
		return
	if bool(game.get("player_guard_broken")):
		_set_status(tr("UI_GUARD_BROKEN"))
		return
	var weapon := game.call("_get_active_weapon") as ItemInstance
	var equipment = game.get("equipment")
	var shield := equipment.call("get_equipped_shield") as ItemInstance if equipment != null else null
	var settings := push_settings(weapon, shield)
	var aim_direction: Vector3 = game.call("_get_mouse_world_direction")
	if aim_direction.length_squared() < 0.0001:
		aim_direction = -player.global_transform.basis.z
	aim_direction.y = 0.0
	aim_direction = aim_direction.normalized()
	game.set("player_push_cooldown", float(settings["cooldown"]))
	if bool(game.call("_simulates_enemies")):
		execute_push(player, aim_direction, settings)
	else:
		game.call("_rpc_request_player_push", aim_direction, str(game.call("_active_weapon_slot_group")))

func push_settings(weapon: ItemInstance, shield: ItemInstance) -> Dictionary:
	var source := weapon if weapon != null else shield
	if source == null:
		return {
			"range": 2.8,
			"arc": 90.0,
			"cooldown": 1.2,
			"knockback": 6.0,
			"stagger": 0.55,
		}
	return {
		"range": source.get_push_range(),
		"arc": shield.get_push_arc() if shield != null else source.get_push_arc(),
		"cooldown": source.get_push_cooldown(),
		"knockback": source.get_push_knockback(),
		"stagger": source.get_push_stagger_duration(),
	}

func perform_attack() -> void:
	var player := game.get("player") as CharacterBody3D
	if float(game.get("player_attack_cooldown")) > 0.0 or bool(game.get("victory")) or bool(game.get("defeat")):
		return
	var active_weapon := game.call("_get_active_weapon") as ItemInstance
	if active_weapon == null:
		_set_status(tr("UI_NO_EQUIPPED_WEAPON"))
		return
	var selected_data: Dictionary = game.call("_get_selected_character_data")
	var archetype = str(selected_data.get("archetype", "físico")).to_lower()
	var is_mage = archetype in ["mágico", "magical"]
	var attack_mode := active_weapon.get_attack_mode()
	if attack_mode == "bow" and archetype not in ["físico", "physical"]:
		_set_status(tr("UI_BOW_REQUIRES_PHYSICAL"))
		return
	var is_bow = attack_mode == "bow"
	var is_magic_ranged = attack_mode == "arcane_focus" and is_mage
	var is_ranged = is_bow or is_magic_ranged
	var attack_range := active_weapon.get_attack_range()
	var aim_direction: Vector3 = game.call("_get_mouse_world_direction")
	if aim_direction.length_squared() < 0.0001:
		aim_direction = -player.global_transform.basis.z
		aim_direction.y = 0.0
		aim_direction = aim_direction.normalized()
	if is_bow and active_weapon.ammo <= 0:
		_set_status(tr("UI_NO_ARROWS"))
		return
	var mana_cost = active_weapon.get_mana_cost() if is_magic_ranged else 0.0
	if float(game.get("player_mana")) < mana_cost:
		_set_status(tr("UI_NOT_ENOUGH_MANA"))
		return

	var weapon_damage := active_weapon.get_damage()
	# El multiplicador por dirección se aplica al impactar el proyectil o por
	# objetivo en melee: con fuego libre no se sabe a quién se va a dar.
	# `backstab_damage_pct` se suma por objetivo cuando el golpe entra por la
	# espalda (`_apply_player_damage_to_enemy()`).
	var damage = float(game.get("player_attack_power")) + float(game.get("temporary_power_bonus")) + weapon_damage
	var talent_bonuses: Dictionary = game.get("player_talent_bonuses")
	var damage_pct := 0.0
	if is_ranged:
		damage_pct = float(talent_bonuses.get("ranged_damage_pct" if is_bow else "magic_damage_pct", 0.0))
	else:
		damage_pct = float(talent_bonuses.get("melee_damage_pct", 0.0))
	damage *= 1.0 + damage_pct / 100.0
	var attack_speed := active_weapon.get_attack_speed()
	# El cliente predice la visual, pero solo el anfitrión consume estado mutable.
	var local_player_is_authority := not bool(game.call("_is_network_game")) or bool(game.call("_is_network_server"))
	if local_player_is_authority:
		if is_bow:
			active_weapon.consume_ammo()
		if mana_cost > 0.0:
			game.set("player_mana", maxf(0.0, float(game.get("player_mana")) - mana_cost))
			var resources = game.get("actor_resources")
			if resources != null:
				resources.call("notify_spent", player, "mana")
		var equipment = game.get("equipment")
		if equipment != null:
			equipment.call("degrade_item", active_weapon)
		if active_weapon.is_broken():
			var local_system = game.call("_local_inventory_system")
			if local_system != null and int(local_system.destroy_broken_items()) > 0:
				game.call("_notify_inventory_changed")
	var attack_color: Color = active_weapon.get_icon_color() if is_ranged else Color.WHITE
	var weapon_type_id := active_weapon.get_damage_type_id()
	if is_magic_ranged:
		# El dardo mágico es perforante y bloqueable, pero no parreable: la
		# marca mágica viaja al contexto al impactar (can_parry = false).
		weapon_type_id = "piercing"
	elif weapon_type_id.is_empty():
		if active_weapon.get_attack_mode() == "bow":
			weapon_type_id = "piercing"
		else:
			weapon_type_id = "slashing"
	if is_ranged:
		# El daño viaja con el proyectil y se aplica al impactar: se puede fallar.
		var projectile_speed := active_weapon.get_projectile_speed()
		var endpoint := player.global_position + aim_direction * attack_range
		if bool(game.call("_simulates_enemies")):
			var on_hit := Callable(self, "on_party_projectile_hit").bind(damage, weapon_type_id, true, true, player, is_magic_ranged)
			spawn_projectile(player, endpoint, attack_color, projectile_speed, attack_range, on_hit)
			game.call("_broadcast_projectile_visual", player.global_position, endpoint, attack_color, projectile_speed, attack_range)
		else:
			# El cliente ve su proyectil al instante; el anfitrión simula el real.
			spawn_projectile(player, endpoint, attack_color, projectile_speed, attack_range)
			game.call("_rpc_request_ranged_shot", aim_direction, str(game.call("_active_weapon_slot_group")))
	else:
		var attack_arc := active_weapon.get_attack_arc()
		var max_targets := active_weapon.get_max_targets()
		var hits: Array[CharacterBody3D] = []
		if bool(game.call("_simulates_enemies")):
			hits = apply_melee_swing(player, aim_direction, damage, weapon_type_id, attack_range, attack_arc, max_targets)
		else:
			# El cliente solo predice a quién alcanza para el mensaje; el daño
			# lo aplica el anfitrión, dueño de los enemigos y de la party.
			_show_attack_arc(player, aim_direction, attack_range, attack_arc)
			hits = melee_targets(player, aim_direction, attack_range, attack_arc, max_targets)
			game.call("_rpc_request_melee_swing", aim_direction, str(game.call("_active_weapon_slot_group")))
		if hits.is_empty():
			_set_status(tr("UI_MELEE_MISS"))
		elif hits.size() == 1:
			var hit_direction := relative_hit_direction(player, hits[0])
			_set_status(tr("UI_MELEE_HIT_STATUS") % tr(str(game.call("_hit_direction_key", hit_direction))))
		else:
			_set_status(tr("UI_MELEE_HIT_MULTI") % hits.size())
	var noise_system = game.get("noise_system")
	if noise_system != null:
		noise_system.call("emit", player.global_position, ATTACK_NOISE_RADIUS, player)
	game.set("player_attack_cooldown", 0.45 / max(0.25, attack_speed))
	if is_bow:
		_set_status(tr("UI_ARROW_ATTACK_STATUS") % [
			active_weapon.ammo,
			active_weapon.get_max_ammo(),
		])
	elif is_magic_ranged:
		_set_status(tr("UI_SPELL_ATTACK_STATUS") % mana_cost)
	game.call("_update_hud")

## Crea el proyectil en la posición del tirador. Sin callback es solo visual
## (clientes); con callback, el anfitrión aplica el daño al impactar.
func spawn_projectile(source: CharacterBody3D, target_position: Vector3, color: Color, speed: float, max_distance: float, on_hit: Callable = Callable()) -> Projectile:
	var projectile := ProjectileScene.instantiate() as Projectile
	game.add_child(projectile)
	# El origen y el objetivo ya son centros de cuerpo: no se les suma altura o
	# el proyectil pasa por encima de la cabeza del enemigo.
	var origin := source.global_position
	var direction := target_position - origin
	if direction.is_zero_approx():
		direction = -source.global_transform.basis.z
	projectile.setup(origin, direction, speed, max_distance, color, on_hit, [source.get_rid()])
	return projectile

## Proyectil visual de un cliente: sin callback, solo dibuja el vuelo.
func create_visual_projectile(origin: Vector3, direction: Vector3, color: Color, speed: float, max_distance: float) -> void:
	var projectile := ProjectileScene.instantiate() as Projectile
	game.add_child(projectile)
	projectile.setup(origin, direction, speed, max_distance, color)

## Impacto de un proyectil del grupo. Golpea al primer cuerpo: enemigos reciben
## daño normal y aliados fuego amigo; el resto de cuerpos solo detiene la flecha.
func on_party_projectile_hit(collider: Object, damage: float, damage_type_id: String, is_ranged: bool, by_player: bool, source: CharacterBody3D, is_magic: bool = false) -> void:
	var target := collider as CharacterBody3D
	if target == null or not is_instance_valid(target) or source == null or not is_instance_valid(source):
		return
	if target.get_meta("downed", false) or target.get_meta("dead", false):
		return
	var player := game.get("player") as CharacterBody3D
	var direction := relative_hit_direction(source, target)
	if target == player or target.get_meta("ally", false):
		apply_friendly_fire(source, target, damage * damage_multiplier_for_direction(direction), damage_type_id, direction, is_ranged, is_magic)
		return
	if not target.get_meta("alive", false):
		return
	var final_damage := maxf(0.0, float(game.call("_apply_player_damage_to_enemy", target, damage, damage_type_id, direction, is_ranged, source, is_magic)))
	show_hit_indicator(target, direction, final_damage)
	if bool(game.call("_is_network_game")) and bool(game.call("_is_network_server")):
		game.call("_broadcast_attack_visual", int(game.call("_ensure_network_enemy_id", target)), direction, final_damage)
	if final_damage > 0.0 and float(target.get_meta("health", 12.0)) <= 0.0:
		game.call("_kill_enemy", target, by_player)

## Impacto de un proyectil enemigo. Puede acertar a otro enemigo: es fuego amigo.
func on_enemy_projectile_hit(collider: Object, enemy: CharacterBody3D, raw_damage: float, damage_type_id: String) -> void:
	var target := collider as CharacterBody3D
	var player := game.get("player") as CharacterBody3D
	if target == null or not is_instance_valid(target) or enemy == null or not is_instance_valid(enemy) or target == enemy:
		return
	if target.get_meta("downed", false) or target.get_meta("dead", false):
		return
	if target == player or target.get_meta("ally", false):
		var direction := relative_hit_direction(enemy, target)
		game.call("_apply_enemy_damage_to_player", enemy, target, raw_damage * damage_multiplier_for_direction(direction), direction)
		return
	if not target.get_meta("alive", false):
		return
	var enemy_direction := relative_hit_direction(enemy, target)
	var final_damage := maxf(0.0, float(game.call("_apply_player_damage_to_enemy", target, raw_damage, damage_type_id, enemy_direction, true, enemy)))
	show_hit_indicator(target, enemy_direction, final_damage)
	if bool(game.call("_is_network_game")) and bool(game.call("_is_network_server")):
		game.call("_broadcast_attack_visual", int(game.call("_ensure_network_enemy_id", target)), enemy_direction, final_damage)
	if final_damage > 0.0 and float(target.get_meta("health", 12.0)) <= 0.0:
		game.call("_kill_enemy", target, false)

func apply_friendly_fire(source: CharacterBody3D, target: CharacterBody3D, raw_damage: float, damage_type_id: String, direction: String, is_ranged: bool = true, is_magic: bool = false) -> void:
	var context := DamageContext.new()
	context.source = source
	context.target = target
	context.raw_damage = raw_damage
	context.damage_type_id = damage_type_id
	context.direction = direction
	context.is_ranged = is_ranged
	# La magia se bloquea de frente, pero no se parrea.
	context.can_parry = not is_magic
	if is_magic:
		context.tags = PackedStringArray(["magic"])
	game.call("_apply_damage_result", target, game.call("_apply_damage_context", context))

func _set_status(text: String) -> void:
	var status_label := game.get("status_label") as Label
	if status_label != null:
		status_label.text = text

func _show_attack_arc(source: CharacterBody3D, direction: Vector3, attack_range: float, attack_arc: float) -> void:
	var visuals = game.get("game_visuals")
	if visuals != null:
		visuals.call("show_attack_arc", game, source, direction, attack_range, attack_arc)

## Construye y aplica el daño del grupo a un enemigo; la mutación final sigue
## en `Game._apply_damage_result`. Devuelve el daño final ya resuelto.
func apply_player_damage_to_enemy(target: CharacterBody3D, raw_damage: float, damage_type_id: String, direction: String, is_ranged: bool, source: CharacterBody3D = null, is_magic: bool = false) -> float:
	if target == null or not is_instance_valid(target):
		return 0.0
	var player := game.get("player") as CharacterBody3D
	var attacker := source if source != null else player
	# Daño posicional: por la espalda duele más. Cada atacante usa sus propios
	# bonus; el anfitrión guarda los del jugador remoto junto a su réplica.
	var final_raw := raw_damage * damage_multiplier_for_direction(direction)
	var talent_bonuses: Dictionary = game.get("player_talent_bonuses") if attacker == player else attacker.get_meta("talent_bonuses", {})
	if direction == "Trasero":
		final_raw *= 1.0 + float(talent_bonuses.get("backstab_damage_pct", 0.0)) / 100.0
	var context := DamageContext.new()
	context.source = attacker
	context.target = target
	context.raw_damage = final_raw
	context.damage_type_id = damage_type_id
	context.direction = direction
	context.is_ranged = is_ranged
	var tags: PackedStringArray = PackedStringArray()
	tags.append("ranged" if is_ranged else "melee")
	if is_magic:
		# Bloqueable de frente, nunca parreable.
		context.can_parry = false
		tags.append("magic")
	if direction == "Trasero":
		tags.append("backstab")
	context.tags = tags
	var result := game.call("_apply_damage_context", context) as DamageResult
	game.call("_apply_damage_result", target, result)
	return result.final_damage
