class_name AbilityExecutor
extends RefCounted

## Ejecuta las habilidades activas asignadas a las ranuras R/F/V/T. En red solo
## predice el visual el cliente; el anfitrión valida aprendida, asignación,
## arquetipo, equipo del set activo, recurso y cooldown desde el actor y su
## inventario autoritativo, nunca desde el cliente. Los bots no castean en v1.

const SLOT_ACTIONS: Array[String] = ["skill_1", "skill_2", "skill_3", "skill_4"]
const SLOT_KEYS: Array[String] = ["R", "F", "V", "T"]

var game: Node3D
var cooldowns: Dictionary = {}
var pending_casts: Array = []

func setup(owner: Node3D) -> void:
	game = owner

func update(delta: float) -> void:
	for actor_key in cooldowns.keys().duplicate():
		var per_actor: Dictionary = cooldowns.get(actor_key, {})
		for ability_id in per_actor.keys().duplicate():
			var left := float(per_actor[ability_id]) - delta
			if left <= 0.0:
				per_actor.erase(ability_id)
			else:
				per_actor[ability_id] = left
		if per_actor.is_empty():
			cooldowns.erase(actor_key)
		else:
			cooldowns[actor_key] = per_actor
	for pending in pending_casts.duplicate():
		_tick_pending_cast(pending, delta)

## Entrada del jugador local: en cliente solo predice el visual y pide el
## casteo al anfitrión; en local/anfitrión ejecuta directamente.
func try_cast_local(slot_index: int) -> bool:
	var player := game.get("player") as CharacterBody3D
	if player == null or not is_instance_valid(player):
		return false
	var assigned: Array = game.get("assigned_abilities")
	if slot_index < 0 or slot_index >= assigned.size() or str(assigned[slot_index]).is_empty():
		_set_status(tr("UI_ABILITY_EMPTY_SLOT"))
		return false
	var ability_id := str(assigned[slot_index])
	var aim := _sanitize_aim(game.call("_get_mouse_world_direction"), player)
	if not bool(game.call("_simulates_enemies")):
		var definition := AbilityCatalog.get_definition(ability_id)
		if definition != null:
			match definition.effect_kind:
				"projectile":
					for i in range(maxi(1, definition.projectile_count)):
						var offset := definition.projectile_spread_degrees * (float(i) - float(definition.projectile_count - 1) * 0.5)
						var shot_aim := aim.rotated(Vector3.UP, deg_to_rad(offset))
						game.call("_spawn_projectile", player, player.global_position + shot_aim * definition.projectile_range, definition.projectile_color, definition.projectile_speed, definition.projectile_range)
				"melee_strike":
					var visuals = game.get("game_visuals")
					if visuals != null:
						visuals.call("show_attack_arc", game, player, aim, definition.bash_range, definition.bash_arc)
		game.call("_rpc_request_ability_cast", slot_index, aim, str(game.call("_active_weapon_slot_group")))
		return true
	return cast_for_actor(player, ability_id, aim)

## Lado anfitrión de la petición de casteo: resuelve la habilidad desde la
## asignación que el propio anfitrión guardó para ese jugador al spawnear.
func cast_remote(sender: CharacterBody3D, slot_index: int, aim_direction: Vector3, weapon_slot_group: String) -> bool:
	if sender == null or not is_instance_valid(sender):
		return false
	var assigned: Array = sender.get_meta("assigned_abilities", []) if sender.has_meta("assigned_abilities") else []
	if slot_index < 0 or slot_index >= assigned.size():
		return false
	return cast_for_actor(sender, str(assigned[slot_index]), aim_direction, weapon_slot_group)

func cast_for_actor(actor: CharacterBody3D, ability_id: String, aim_direction: Vector3, weapon_slot_group: String = "") -> bool:
	if actor == null or not is_instance_valid(actor):
		return false
	if bool(actor.get_meta("downed", false)) or bool(actor.get_meta("dead", false)) or bool(actor.get_meta("pounced", false)):
		return false
	var definition := AbilityCatalog.get_definition(ability_id)
	if definition == null:
		return false
	if not ability_id in _actor_learned(actor) or not ability_id in _actor_assigned(actor):
		return _reject(actor, "UI_ABILITY_NOT_LEARNED")
	var is_mage := _actor_archetype(actor) in ["mágico", "magico", "magical"]
	if definition.is_spell() != is_mage:
		return _reject(actor, "UI_ABILITY_NOT_LEARNED")
	# El escudo de mago es sostenido: si ya está activo, este casteo lo apaga
	# (sin coste ni cooldown); la absorción con maná ocurre al recibir daño.
	if definition.effect_kind == "mage_shield" and bool(actor.get_meta("mage_shield_active", false)):
		actor.set_meta("mage_shield_active", false)
		return true
	if _cooldown_left(actor, ability_id) > 0.0:
		return _reject(actor, "UI_ABILITY_COOLDOWN")
	var reject_key := _check_requirement(actor, definition, weapon_slot_group)
	if not reject_key.is_empty():
		return _reject(actor, reject_key)
	var cost_kind := definition.cost_type.to_lower()
	if _resource_available(actor, cost_kind) < definition.cost:
		return _reject(actor, "UI_NOT_ENOUGH_MANA" if cost_kind == "mana" else "UI_NOT_ENOUGH_ENERGY")
	var aim := _sanitize_aim(aim_direction, actor)
	var heal_target: CharacterBody3D = null
	if definition.effect_kind == "heal_ally":
		heal_target = _pick_heal_target(actor, aim, definition)
		if heal_target == null:
			return _reject(actor, "UI_ABILITY_NO_TARGET")
	_spend_resource(actor, cost_kind, definition.cost)
	_start_cooldown(actor, ability_id, definition.cooldown)
	match definition.effect_kind:
		"projectile":
			_cast_projectile(actor, aim, definition, weapon_slot_group)
		"melee_strike":
			_cast_melee_strike(actor, aim, definition)
		"mage_shield":
			actor.set_meta("mage_shield_active", true)
			actor.set_meta("mage_shield_ratio", definition.shield_mana_per_damage)
		"heal_ally":
			pending_casts.append({
				"actor": actor,
				"target": heal_target,
				"definition": definition,
				"remaining": definition.cast_time,
			})
	return true

## Requisito de equipo en el set activo; devuelve la clave de rechazo o "".
func _check_requirement(actor: CharacterBody3D, definition: AbilityDefinition, weapon_slot_group: String) -> String:
	match definition.required_equipment:
		"focus":
			var focus_weapon := _resolve_weapon(actor, weapon_slot_group)
			if focus_weapon == null or focus_weapon.is_broken() or focus_weapon.get_attack_mode() != "arcane_focus":
				return "UI_ABILITY_REQUIRES_FOCUS"
		"bow":
			var bow := _resolve_weapon(actor, weapon_slot_group)
			if bow == null or bow.is_broken() or bow.get_attack_mode() != "bow" or not bow.has_ammo():
				return "UI_ABILITY_REQUIRES_BOW"
		"melee_weapon":
			var melee := _resolve_weapon(actor, weapon_slot_group)
			if melee == null or melee.is_broken() or melee.get_attack_mode() != "melee":
				return "UI_ABILITY_REQUIRES_MELEE"
		"shield":
			var shield := _resolve_shield(actor, weapon_slot_group)
			if shield == null or shield.is_broken():
				return "UI_ABILITY_REQUIRES_SHIELD"
	return ""

func _cast_projectile(actor: CharacterBody3D, aim: Vector3, definition: AbilityDefinition, weapon_slot_group: String) -> void:
	var raw_damage := _raw_damage(actor, definition)
	var homing_target: CharacterBody3D = null
	if definition.homing:
		homing_target = _pick_homing_target(actor, aim, definition.projectile_range)
	var peer_id := int(actor.get_meta("peer_id", 0)) if bool(actor.get_meta("network_player", false)) else 0
	var bow_weapon: ItemInstance = null
	for i in range(maxi(1, definition.projectile_count)):
		if definition.required_equipment == "bow":
			if bow_weapon == null:
				bow_weapon = _resolve_weapon(actor, weapon_slot_group)
			if bow_weapon == null or not bow_weapon.has_ammo():
				break
			bow_weapon.consume_ammo()
		var offset_deg := definition.projectile_spread_degrees * (float(i) - float(definition.projectile_count - 1) * 0.5)
		var shot_aim := aim.rotated(Vector3.UP, deg_to_rad(offset_deg)) if definition.projectile_count > 1 else aim
		var endpoint := actor.global_position + shot_aim * definition.projectile_range
		if homing_target != null:
			endpoint = homing_target.global_position
		var on_hit := Callable(self, "_on_projectile_hit").bind(actor, raw_damage, definition)
		var projectile = game.call("_spawn_projectile", actor, endpoint, definition.projectile_color, definition.projectile_speed, definition.projectile_range, on_hit)
		if homing_target != null and projectile != null:
			projectile.call("set_homing", homing_target, definition.homing_turn_rate)
		game.call("_broadcast_projectile_visual", actor.global_position, endpoint, definition.projectile_color, definition.projectile_speed, definition.projectile_range, peer_id)

func _on_projectile_hit(collider: Object, source: CharacterBody3D, raw_damage: float, definition: AbilityDefinition) -> void:
	var target := collider as CharacterBody3D
	if target == null or not is_instance_valid(target) or source == null or not is_instance_valid(source):
		return
	if bool(target.get_meta("downed", false)) or bool(target.get_meta("dead", false)):
		return
	var combat = game.get("player_combat")
	var player := game.get("player") as CharacterBody3D
	var direction := str(combat.call("relative_hit_direction", source, target))
	var is_magic: bool = definition.is_spell()
	var final_damage := -1.0
	if target == player or bool(target.get_meta("ally", false)):
		combat.call("apply_friendly_fire", source, target, raw_damage * float(combat.call("damage_multiplier_for_direction", direction)), definition.damage_type_id, direction, true, is_magic)
	else:
		if not bool(target.get_meta("alive", false)):
			return
		final_damage = float(game.call("_apply_player_damage_to_enemy", target, raw_damage, definition.damage_type_id, direction, true, source, is_magic))
		combat.call("show_hit_indicator", target, direction, final_damage)
		if bool(game.call("_is_network_game")) and bool(game.call("_is_network_server")):
			game.call("_broadcast_attack_visual", int(game.call("_ensure_network_enemy_id", target)), direction, final_damage)
	# El impacto empuja (y puede rescatar de un pounce). Solo en la ruta enemiga.
	if final_damage >= 0.0 and definition.impact_knockback > 0.0:
		var enemy_system = game.get("enemy_system")
		if enemy_system != null:
			enemy_system.call("apply_push", target, target.global_position - source.global_position, definition.impact_knockback, definition.impact_stagger)
	if definition.applies_fire:
		game.call("apply_on_fire", target, definition.fire_tick_damage, definition.fire_tick_interval, definition.fire_linger_duration)
	_apply_slow_on_hit(target, definition)
	if final_damage > 0.0 and float(target.get_meta("health", 12.0)) <= 0.0:
		game.call("_kill_enemy", target, source == player)

func _cast_melee_strike(actor: CharacterBody3D, aim: Vector3, definition: AbilityDefinition) -> void:
	var raw_damage := _raw_damage(actor, definition)
	var visuals = game.get("game_visuals")
	if visuals != null:
		visuals.call("show_attack_arc", game, actor, aim, definition.bash_range, definition.bash_arc)
	var combat = game.get("player_combat")
	var player := game.get("player") as CharacterBody3D
	var targets: Array = combat.call("melee_targets", actor, aim, definition.bash_range, definition.bash_arc, definition.bash_max_targets)
	for target_value in targets:
		var target := target_value as CharacterBody3D
		if target == null or not is_instance_valid(target):
			continue
		var direction := str(combat.call("relative_hit_direction", actor, target))
		if target == player or bool(target.get_meta("ally", false)):
			combat.call("apply_friendly_fire", actor, target, raw_damage * float(combat.call("damage_multiplier_for_direction", direction)), definition.damage_type_id, direction, false, false)
			_apply_slow_on_hit(target, definition)
			continue
		if not bool(target.get_meta("alive", false)):
			continue
		var final_damage := float(game.call("_apply_player_damage_to_enemy", target, raw_damage, definition.damage_type_id, direction, false, actor, false))
		combat.call("show_hit_indicator", target, direction, final_damage)
		if bool(game.call("_is_network_game")) and bool(game.call("_is_network_server")):
			game.call("_broadcast_attack_visual", int(game.call("_ensure_network_enemy_id", target)), direction, final_damage)
		var enemy_system = game.get("enemy_system")
		if enemy_system != null and definition.bash_knockback > 0.0:
			enemy_system.call("apply_push", target, target.global_position - actor.global_position, definition.bash_knockback, definition.bash_stagger)
		_apply_slow_on_hit(target, definition)
		if final_damage > 0.0 and float(target.get_meta("health", 12.0)) <= 0.0:
			game.call("_kill_enemy", target, actor == player)

func _apply_slow_on_hit(target: CharacterBody3D, definition: AbilityDefinition) -> void:
	if definition.on_hit_slow_duration <= 0.0:
		return
	var statuses = game.get("status_effects")
	if statuses != null:
		statuses.call("apply_slow", target, definition.on_hit_slow_factor, definition.on_hit_slow_duration)

func _tick_pending_cast(pending: Dictionary, delta: float) -> void:
	var actor := pending.get("actor") as CharacterBody3D
	var target := pending.get("target") as CharacterBody3D
	var definition := pending.get("definition") as AbilityDefinition
	if actor == null or not is_instance_valid(actor) or target == null or not is_instance_valid(target) or definition == null:
		pending_casts.erase(pending)
		return
	var is_local := _is_local_player(actor)
	if bool(actor.get_meta("downed", false)) or bool(actor.get_meta("dead", false)) or bool(actor.get_meta("pounced", false)) or bool(target.get_meta("dead", false)):
		pending_casts.erase(pending)
		if is_local:
			game.call("_clear_action_progress")
		return
	pending["remaining"] = float(pending.get("remaining", 0.0)) - delta
	if float(pending["remaining"]) > 0.0:
		if is_local and definition.cast_time > 0.0:
			game.call("_set_action_progress", "UI_ABILITY_CASTING", clampf(1.0 - float(pending["remaining"]) / definition.cast_time, 0.0, 1.0))
		return
	pending_casts.erase(pending)
	if is_local:
		game.call("_clear_action_progress")
	if actor.global_position.distance_to(target.global_position) <= definition.heal_range * 1.5:
		game.call("_heal_party_member", target, definition.heal_amount)

func _pick_homing_target(actor: CharacterBody3D, aim: Vector3, attack_range: float) -> CharacterBody3D:
	var combat = game.get("player_combat")
	if combat == null:
		return null
	var best: CharacterBody3D = null
	var best_distance := INF
	for candidate_value in combat.call("party_actors", actor):
		var candidate := candidate_value as CharacterBody3D
		if candidate == null or bool(candidate.get_meta("ally", false)) or not bool(candidate.get_meta("alive", false)):
			continue
		var to_candidate := candidate.global_position - actor.global_position
		to_candidate.y = 0.0
		var distance := to_candidate.length()
		if distance <= 0.01 or distance > attack_range:
			continue
		if aim.angle_to(to_candidate.normalized()) > deg_to_rad(35.0):
			continue
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best

func _pick_heal_target(actor: CharacterBody3D, aim: Vector3, definition: AbilityDefinition) -> CharacterBody3D:
	var candidates: Array = []
	candidates.append_array(game.get("allied_bots"))
	var remote_players: Dictionary = game.get("remote_players")
	candidates.append_array(remote_players.values())
	var local_player := game.get("player") as CharacterBody3D
	if local_player != null and actor != local_player:
		candidates.append(local_player)
	var best: CharacterBody3D = null
	var best_fraction := 2.0
	var seen: Dictionary = {}
	for candidate_value in candidates:
		var candidate := candidate_value as CharacterBody3D
		if candidate == null or not is_instance_valid(candidate) or candidate == actor:
			continue
		var key := candidate.get_instance_id()
		if key in seen:
			continue
		seen[key] = true
		if bool(candidate.get_meta("dead", false)) or not bool(candidate.get_meta("alive", false)):
			continue
		var to_candidate := candidate.global_position - actor.global_position
		to_candidate.y = 0.0
		var distance := to_candidate.length()
		if distance > definition.heal_range:
			continue
		# Como la venda: vale cualquier aliado en alcance, sin cono de mira.
		var fraction := _health_fraction(candidate)
		if fraction < best_fraction:
			best_fraction = fraction
			best = candidate
	return best

func _health_fraction(actor: CharacterBody3D) -> float:
	if _is_local_player(actor):
		var max_health := float(game.get("player_max_health"))
		return float(game.get("player_health")) / max_health if max_health > 0.0 else 1.0
	var max_health := float(actor.get_meta("max_health", 0.0))
	return float(actor.get_meta("health", 0.0)) / max_health if max_health > 0.0 else 1.0

## Barrera sostenida activa en este actor (escudo de mago).
func is_shield_active(actor: CharacterBody3D) -> bool:
	return actor != null and is_instance_valid(actor) and bool(actor.get_meta("mage_shield_active", false))

## El jugador local está canalizando (curación): no camina ni ataca.
func is_channeling_local() -> bool:
	var player := game.get("player") as CharacterBody3D
	if player == null:
		return false
	for pending in pending_casts:
		if pending.get("actor") == player:
			return true
	return false

func _is_local_player(actor: CharacterBody3D) -> bool:
	return actor == game.get("player")

func _actor_archetype(actor: CharacterBody3D) -> String:
	return str(actor.get_meta("archetype", "físico")).to_lower()

func _actor_learned(actor: CharacterBody3D) -> Array:
	if _is_local_player(actor):
		return TalentCatalog.get_learned_abilities(game.call("_get_selected_character_data"))
	return actor.get_meta("learned_abilities", []) if actor.has_meta("learned_abilities") else []

func _actor_assigned(actor: CharacterBody3D) -> Array:
	if _is_local_player(actor):
		return game.get("assigned_abilities")
	return actor.get_meta("assigned_abilities", []) if actor.has_meta("assigned_abilities") else []

func _actor_system(actor: CharacterBody3D) -> InventorySystem:
	if _is_local_player(actor):
		return game.call("_local_inventory_system") as InventorySystem
	var remote_inventories: Dictionary = game.get("remote_inventories")
	return remote_inventories.get(int(actor.get_meta("peer_id", -1))) as InventorySystem

func _resolve_weapon(actor: CharacterBody3D, weapon_slot_group: String) -> ItemInstance:
	if _is_local_player(actor):
		return game.call("_get_active_weapon") as ItemInstance
	var system := _actor_system(actor)
	if system == null:
		return null
	var group := weapon_slot_group if weapon_slot_group in ["weapon_1", "weapon_2"] else "weapon_1"
	return game.call("_get_inventory_weapon", system, group) as ItemInstance

## El escudo debe estar en la mano secundaria del set activo (weapon_X_2),
## igual que el foco en la principal: un escudo en el otro set no habilita
## el golpe. En remoto el grupo sale de la petición, como el arma.
func _resolve_shield(actor: CharacterBody3D, weapon_slot_group: String = "") -> ItemInstance:
	var system := _actor_system(actor)
	if system == null:
		return null
	var group := weapon_slot_group
	if _is_local_player(actor):
		group = str(game.call("_active_weapon_slot_group"))
	if group not in ["weapon_1", "weapon_2"]:
		group = "weapon_1"
	var shield := system.equipped.get(group + "_2") as ItemInstance
	if shield != null and shield.get_item_type() == ItemDefinition.TYPE_SHIELD:
		return shield
	return null

func _resource_available(actor: CharacterBody3D, cost_kind: String) -> float:
	if _is_local_player(actor):
		return float(game.get("player_mana")) if cost_kind == "mana" else float(game.get("player_energy"))
	return float(actor.get_meta(cost_kind, 0.0))

func _spend_resource(actor: CharacterBody3D, cost_kind: String, amount: float) -> void:
	if _is_local_player(actor):
		if cost_kind == "mana":
			game.set("player_mana", maxf(0.0, float(game.get("player_mana")) - amount))
		else:
			game.set("player_energy", maxf(0.0, float(game.get("player_energy")) - amount))
	else:
		actor.set_meta(cost_kind, maxf(0.0, _resource_available(actor, cost_kind) - amount))
	var resources = game.get("actor_resources")
	if resources != null:
		resources.call("notify_spent", actor, cost_kind)

func _raw_damage(actor: CharacterBody3D, definition: AbilityDefinition) -> float:
	var power_component := 0.0
	var bonuses: Dictionary = {}
	if _is_local_player(actor):
		power_component = float(game.get("player_attack_power")) + float(game.get("temporary_power_bonus"))
		bonuses = game.get("player_talent_bonuses")
	else:
		power_component = float(actor.get_meta("attack_power", 0.0)) + float(actor.get_meta("temporary_power_bonus", 0.0))
		bonuses = actor.get_meta("talent_bonuses", {})
	var pct_key := "melee_damage_pct"
	if definition.effect_kind == "projectile":
		pct_key = "magic_damage_pct" if definition.is_spell() else "ranged_damage_pct"
	return (definition.damage + power_component) * (1.0 + float(bonuses.get(pct_key, 0.0)) / 100.0)

## Restante de cooldown de una habilidad de un actor (lo lee el HUD).
func cooldown_remaining(actor: CharacterBody3D, ability_id: String) -> float:
	return _cooldown_left(actor, ability_id)

func _cooldown_left(actor: CharacterBody3D, ability_id: String) -> float:
	var per_actor: Dictionary = cooldowns.get(actor.get_instance_id(), {})
	return float(per_actor.get(ability_id, 0.0))

func _start_cooldown(actor: CharacterBody3D, ability_id: String, duration: float) -> void:
	var key := actor.get_instance_id()
	var per_actor: Dictionary = cooldowns.get(key, {})
	per_actor[ability_id] = duration
	cooldowns[key] = per_actor

func _sanitize_aim(direction: Vector3, actor: CharacterBody3D) -> Vector3:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		flat = -actor.global_transform.basis.z
		flat.y = 0.0
	if flat.length_squared() < 0.0001:
		return Vector3.FORWARD
	return flat.normalized()

func _reject(actor: CharacterBody3D, key: String) -> bool:
	if _is_local_player(actor):
		_set_status(tr(key))
	return false

func _set_status(text: String) -> void:
	var status_label := game.get("status_label") as Label
	if status_label != null:
		status_label.text = text
