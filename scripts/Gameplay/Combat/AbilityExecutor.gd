class_name AbilityExecutor
extends RefCounted

## Ejecuta las habilidades activas asignadas a las ranuras R/F/V/T (muestra:
## bola de fuego y golpe con escudo). En red solo predice el visual el cliente;
## el anfitrión valida aprendida, asignación, arquetipo, equipo, recurso y
## cooldown desde el actor y su inventario autoritativo, nunca desde el cliente.

const SLOT_ACTIONS: Array[String] = ["skill_1", "skill_2", "skill_3", "skill_4"]
const SLOT_KEYS: Array[String] = ["R", "F", "V", "T"]

var game: Node3D
var cooldowns: Dictionary = {}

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
			if definition.effect_kind == "fireball_projectile":
				game.call("_spawn_projectile", player, player.global_position + aim * definition.projectile_range, definition.projectile_color, definition.projectile_speed, definition.projectile_range)
			elif definition.effect_kind == "shield_bash":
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
	if _cooldown_left(actor, ability_id) > 0.0:
		return _reject(actor, "UI_ABILITY_COOLDOWN")
	match definition.effect_kind:
		"fireball_projectile":
			var weapon := _resolve_weapon(actor, weapon_slot_group)
			if weapon == null or weapon.is_broken() or weapon.get_attack_mode() != "arcane_focus":
				return _reject(actor, "UI_ABILITY_REQUIRES_FOCUS")
		"shield_bash":
			var shield := _resolve_shield(actor, weapon_slot_group)
			if shield == null or shield.is_broken():
				return _reject(actor, "UI_ABILITY_REQUIRES_SHIELD")
	var cost_kind := definition.cost_type.to_lower()
	if _resource_available(actor, cost_kind) < definition.cost:
		return _reject(actor, "UI_NOT_ENOUGH_MANA" if cost_kind == "mana" else "UI_NOT_ENOUGH_ENERGY")
	_spend_resource(actor, cost_kind, definition.cost)
	_start_cooldown(actor, ability_id, definition.cooldown)
	var aim := _sanitize_aim(aim_direction, actor)
	match definition.effect_kind:
		"fireball_projectile":
			_cast_fireball(actor, aim, definition)
		"shield_bash":
			_cast_bash(actor, aim, definition)
	return true

func _cast_fireball(actor: CharacterBody3D, aim: Vector3, definition: AbilityDefinition) -> void:
	var raw_damage := _raw_damage(actor, definition)
	var endpoint := actor.global_position + aim * definition.projectile_range
	var on_hit := Callable(self, "_on_fireball_hit").bind(actor, raw_damage, definition)
	game.call("_spawn_projectile", actor, endpoint, definition.projectile_color, definition.projectile_speed, definition.projectile_range, on_hit)
	var peer_id := int(actor.get_meta("peer_id", 0)) if bool(actor.get_meta("network_player", false)) else 0
	game.call("_broadcast_projectile_visual", actor.global_position, endpoint, definition.projectile_color, definition.projectile_speed, definition.projectile_range, peer_id)

func _on_fireball_hit(collider: Object, source: CharacterBody3D, raw_damage: float, definition: AbilityDefinition) -> void:
	var target := collider as CharacterBody3D
	if target == null or not is_instance_valid(target) or source == null or not is_instance_valid(source):
		return
	if bool(target.get_meta("downed", false)) or bool(target.get_meta("dead", false)):
		return
	var combat = game.get("player_combat")
	var player := game.get("player") as CharacterBody3D
	var direction := str(combat.call("relative_hit_direction", source, target))
	var final_damage := -1.0
	if target == player or bool(target.get_meta("ally", false)):
		combat.call("apply_friendly_fire", source, target, raw_damage * float(combat.call("damage_multiplier_for_direction", direction)), "fire", direction, true, true)
	else:
		if not bool(target.get_meta("alive", false)):
			return
		final_damage = float(game.call("_apply_player_damage_to_enemy", target, raw_damage, "fire", direction, true, source, true))
		combat.call("show_hit_indicator", target, direction, final_damage)
		if bool(game.call("_is_network_game")) and bool(game.call("_is_network_server")):
			game.call("_broadcast_attack_visual", int(game.call("_ensure_network_enemy_id", target)), direction, final_damage)
	# El impacto empuja (y puede rescatar de un pounce), igual que el golpe con escudo.
	# Solo en la ruta enemiga (final_damage >= 0); el fuego amigo no empuja.
	if final_damage >= 0.0 and definition.impact_knockback > 0.0:
		var enemy_system = game.get("enemy_system")
		if enemy_system != null:
			enemy_system.call("apply_push", target, target.global_position - source.global_position, definition.impact_knockback, definition.impact_stagger)
	#shortcut: al aliado se le prende al impactar aunque el bloqueo absorba el golpe; si se quiere precisión, aplicar según daño final.
	game.call("apply_on_fire", target, definition.fire_tick_damage, definition.fire_tick_interval, definition.fire_linger_duration)
	if final_damage > 0.0 and float(target.get_meta("health", 12.0)) <= 0.0:
		game.call("_kill_enemy", target, source == player)

func _cast_bash(actor: CharacterBody3D, aim: Vector3, definition: AbilityDefinition) -> void:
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
			combat.call("apply_friendly_fire", actor, target, raw_damage * float(combat.call("damage_multiplier_for_direction", direction)), "bludgeoning", direction, false, false)
			continue
		if not bool(target.get_meta("alive", false)):
			continue
		var final_damage := float(game.call("_apply_player_damage_to_enemy", target, raw_damage, "bludgeoning", direction, false, actor, false))
		combat.call("show_hit_indicator", target, direction, final_damage)
		if bool(game.call("_is_network_game")) and bool(game.call("_is_network_server")):
			game.call("_broadcast_attack_visual", int(game.call("_ensure_network_enemy_id", target)), direction, final_damage)
		var enemy_system = game.get("enemy_system")
		if enemy_system != null:
			enemy_system.call("apply_push", target, target.global_position - actor.global_position, definition.bash_knockback, definition.bash_stagger)
		if final_damage > 0.0 and float(target.get_meta("health", 12.0)) <= 0.0:
			game.call("_kill_enemy", target, actor == player)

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
	var pct_key := "magic_damage_pct" if definition.effect_kind == "fireball_projectile" else "melee_damage_pct"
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
