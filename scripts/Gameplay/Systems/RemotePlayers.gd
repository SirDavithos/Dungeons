class_name RemotePlayers
extends RefCounted

const NETWORK_MAX_ATTACK_RANGE: float = 24.0
const NETWORK_MIN_ATTACK_INTERVAL_MSEC: int = 100

var game: Node3D

func setup(owner: Node3D) -> void:
	game = owner

func update_network_player_sync(delta: float) -> void:
	var room_manager = game.get_node_or_null("/root/RoomManager")
	if not bool(game.call("_is_network_game")):
		return
	var api := game.call("_network_api") as MultiplayerAPI
	if api == null:
		return
	var player := game.get("player") as CharacterBody3D
	if player == null or not player.is_inside_tree():
		return
	var timer := float(game.get("network_player_sync_timer")) - delta
	game.set("network_player_sync_timer", timer)
	if timer > 0.0:
		return
	game.set("network_player_sync_timer", 0.1)
	var party_spawn = game.get("party_spawn")
	if party_spawn != null:
		party_spawn.call("sync_network_players")
	if api.is_server():
		var enemy_sync = game.get("enemy_sync")
		if enemy_sync != null:
			enemy_sync.call("send_enemy_snapshot")
		var party_sync = game.get("party_sync")
		if party_sync != null:
			party_sync.call("send_party_state")
		var session_timer := float(game.get("network_session_state_timer")) + 0.1
		if session_timer >= 1.0:
			# Reenvío periódico: el cliente puede no haber cargado la escena aún.
			session_timer = 0.0
			game.set("last_session_state", {})
		game.set("network_session_state_timer", session_timer)
		if enemy_sync != null:
			enemy_sync.call("send_session_state")
	var local_peer_id := api.get_unique_id()
	if room_manager.is_host:
		game.call("_rpc_broadcast_player_transform", local_peer_id, player.global_position, player.rotation.y, bool(game.get("player_blocking")), float(game.get("player_parry_timer")) > 0.0)
	else:
		game.call("_rpc_submit_player_transform", local_peer_id, player.global_position, player.rotation.y, bool(game.get("player_blocking")))

## Valida al remitente de una petición de ataque y marca su cadencia. Devuelve
## null si no puede atacar ahora.
func validated_attack_sender() -> CharacterBody3D:
	var api := game.call("_network_api") as MultiplayerAPI
	if api == null or not api.is_server():
		return null
	var sender_id := api.get_remote_sender_id()
	if sender_id <= 1:
		return null
	var remote_players: Dictionary = game.get("remote_players")
	var sender_actor := remote_players.get(sender_id) as CharacterBody3D
	if sender_actor == null or not is_instance_valid(sender_actor) or not sender_actor.is_inside_tree():
		return null
	var remote_inventories: Dictionary = game.get("remote_inventories")
	if not remote_inventories.has(sender_id):
		return null
	if not bool(sender_actor.get_meta("alive", false)) or bool(sender_actor.get_meta("downed", false)) or bool(sender_actor.get_meta("dead", false)) or bool(sender_actor.get_meta("pounced", false)):
		return null
	var now := Time.get_ticks_msec()
	var attack_times: Dictionary = game.get("network_attack_times")
	if (
		attack_times.has(sender_id)
		and now - int(attack_times[sender_id]) < NETWORK_MIN_ATTACK_INTERVAL_MSEC
	):
		return null
	attack_times[sender_id] = now
	return sender_actor

func sanitize_aim_direction(direction: Vector3, source: CharacterBody3D) -> Vector3:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		flat = -source.global_transform.basis.z
		flat.y = 0.0
	if flat.length_squared() < 0.0001:
		return Vector3.FORWARD
	return flat.normalized()

## Lado anfitrión de `_request_player_push` en `Game.gd`, que conserva la validación del remitente.
func handle_player_push(sender_actor: CharacterBody3D, aim_direction: Vector3, weapon_slot: String) -> void:
	var remote_inventories: Dictionary = game.get("remote_inventories")
	var system := remote_inventories.get(int(sender_actor.get_meta("peer_id", -1))) as InventorySystem
	if system == null or weapon_slot not in ["weapon_1", "weapon_2"]:
		return
	var weapon := game.call("_get_inventory_weapon", system, weapon_slot) as ItemInstance
	var shield: ItemInstance = null
	for entry in system.equipped.values():
		var item := entry as ItemInstance
		if item != null and item.get_item_type() == ItemDefinition.TYPE_SHIELD:
			shield = item
			break
	var settings: Dictionary = game.call("_push_settings", weapon, shield)
	var api := game.call("_network_api") as MultiplayerAPI
	var sender_id := api.get_remote_sender_id() if api != null else -1
	var now := Time.get_ticks_msec()
	var push_times: Dictionary = game.get("network_push_times")
	if (
		push_times.has(sender_id)
		and now - int(push_times[sender_id]) < int(float(settings["cooldown"]) * 1000.0)
	):
		return
	push_times[sender_id] = now
	game.call("_execute_player_push", sender_actor, sanitize_aim_direction(aim_direction, sender_actor), settings)

## Resuelve un golpe/disparo remoto derivando todo del inventario autoritativo:
## nunca acepta daño ni estadísticas del cliente.
func resolve_remote_player_attack(sender: CharacterBody3D, aim_direction: Vector3, weapon_slot: String, expect_ranged: bool) -> void:
	if sender == null or not is_instance_valid(sender) or weapon_slot not in ["weapon_1", "weapon_2"]:
		return
	var peer_id := int(sender.get_meta("peer_id", -1))
	var remote_inventories: Dictionary = game.get("remote_inventories")
	var system := remote_inventories.get(peer_id) as InventorySystem
	if system == null:
		return
	var weapon := game.call("_get_inventory_weapon", system, weapon_slot) as ItemInstance
	if weapon == null or weapon.is_broken() or weapon.get_item_type() not in [
		ItemDefinition.TYPE_WEAPON,
		ItemDefinition.TYPE_FOCUS,
		ItemDefinition.TYPE_SHIELD,
	]:
		return
	if float(sender.get_meta("attack_cooldown", 0.0)) > 0.0:
		return
	var archetype := str(sender.get_meta("archetype", "físico")).to_lower()
	var is_mage := archetype in ["mágico", "magical"]
	var is_bow := weapon.get_attack_mode() == "bow"
	var is_magic_ranged := weapon.get_attack_mode() == "arcane_focus" and is_mage
	var is_ranged := is_bow or is_magic_ranged
	if is_ranged != expect_ranged or (is_bow and archetype not in ["físico", "physical"]):
		return
	if is_bow and weapon.ammo <= 0:
		return
	var mana_cost := weapon.get_mana_cost() if is_magic_ranged else 0.0
	var mana := float(sender.get_meta("mana", 0.0))
	if mana < mana_cost:
		return
	var attack_range := minf(weapon.get_attack_range(), NETWORK_MAX_ATTACK_RANGE)
	var attack_direction := sanitize_aim_direction(aim_direction, sender)
	var attack_power := float(sender.get_meta("attack_power", 0.0))
	var temporary_power := float(sender.get_meta("temporary_power_bonus", 0.0))
	var talent_bonuses := sender.get_meta("talent_bonuses", {}) as Dictionary
	var weapon_damage := weapon.get_damage()
	var raw_damage := attack_power + temporary_power + weapon_damage
	var damage_bonus_key := "ranged_damage_pct" if is_bow else "magic_damage_pct" if is_magic_ranged else "melee_damage_pct"
	raw_damage *= 1.0 + float(talent_bonuses.get(damage_bonus_key, 0.0)) / 100.0
	var damage_type_id := weapon.get_damage_type_id()
	if is_magic_ranged:
		# Dardo mágico perforante (bloqueable, no parreable al impactar).
		damage_type_id = "piercing"
	elif damage_type_id.is_empty():
		damage_type_id = "piercing" if is_bow else "slashing"
	if is_bow:
		weapon.consume_ammo()
	if mana_cost > 0.0:
		sender.set_meta("mana", maxf(0.0, mana - mana_cost))
		var resources = game.get("actor_resources")
		if resources != null:
			resources.call("notify_spent", sender, "mana")
	var equipment = game.get("equipment")
	if equipment != null:
		equipment.call("degrade_item", weapon)
	# El envío autoritativo de abajo (peer_id/system ya resueltos) replica la rotura.
	if weapon.is_broken() and system.destroy_broken_items() > 0 and equipment != null:
		equipment.call("update_remote_actor_equipment", sender)
	sender.set_meta("attack_cooldown", 0.45 / maxf(0.25, weapon.get_attack_speed()))
	if is_ranged:
		var endpoint := sender.global_position + attack_direction * attack_range
		var projectile_speed := weapon.get_projectile_speed()
		var attack_color := weapon.get_icon_color()
		var on_hit := Callable(game, "_on_party_projectile_hit").bind(raw_damage, damage_type_id, true, true, sender, is_magic_ranged)
		game.call("_spawn_projectile", sender, endpoint, attack_color, projectile_speed, attack_range, on_hit)
		var api := game.call("_network_api") as MultiplayerAPI
		game.call("_broadcast_projectile_visual", sender.global_position, endpoint, attack_color, projectile_speed, attack_range, api.get_remote_sender_id() if api != null else 0)
	else:
		game.call(
			"_apply_melee_swing",
			sender,
			attack_direction,
			raw_damage,
			damage_type_id,
			attack_range,
			weapon.get_attack_arc(),
			weapon.get_max_targets()
		)
	game.call("_send_authoritative_inventory", peer_id)
	var party_sync = game.get("party_sync")
	if party_sync != null:
		party_sync.call("send_party_state")

## Lado cliente de `_sync_attack_visual` en `Game.gd`, que conserva la guardia de rol.
func apply_attack_visual(enemy_id: int, direction: String, damage: float) -> void:
	var enemy_sync = game.get("enemy_sync")
	var enemy := enemy_sync.call("find_enemy_by_network_id", enemy_id) as CharacterBody3D if enemy_sync != null else null
	if enemy == null or not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return
	game.call("_show_hit_indicator", enemy, direction, damage)

## Lado anfitrión de `_submit_player_transform` en `Game.gd`, que conserva la guardia de remitente.
func submit_player_transform_received(peer_id: int, new_position: Vector3, yaw: float, blocking: bool) -> void:
	apply_remote_player_transform(peer_id, new_position, yaw, blocking, false)
	var remote_players: Dictionary = game.get("remote_players")
	var remote_actor := remote_players.get(peer_id) as CharacterBody3D
	if remote_actor != null and is_instance_valid(remote_actor):
		game.call(
			"_rpc_broadcast_player_transform",
			peer_id,
			remote_actor.global_position,
			remote_actor.rotation.y,
			bool(remote_actor.get_meta("blocking", false)),
			float(remote_actor.get_meta("parry_timer", 0.0)) > 0.0
		)

## Lado anfitrión de `_request_player_parry` en `Game.gd`, que conserva las guardias de rol.
func handle_player_parry(peer_id: int) -> void:
	var remote_players: Dictionary = game.get("remote_players")
	var actor := remote_players.get(peer_id) as CharacterBody3D
	if actor == null or not is_instance_valid(actor):
		return
	var remote_inventories: Dictionary = game.get("remote_inventories")
	if not remote_inventories.has(peer_id):
		return
	if not actor.get_meta("alive", false) or actor.get_meta("downed", false) or actor.get_meta("dead", false) or actor.get_meta("pounced", false) or actor.get_meta("guard_broken", false):
		return
	var now := Time.get_ticks_msec()
	var parry_times: Dictionary = game.get("network_parry_times")
	if (
		parry_times.has(peer_id)
		and now - int(parry_times[peer_id]) < 180
	):
		return
	parry_times[peer_id] = now
	actor.set_meta("blocking", false)
	actor.set_meta("parry_timer", 0.18)

func apply_remote_player_transform(peer_id: int, new_position: Vector3, yaw: float, blocking: bool, parrying: bool) -> void:
	if not game.is_inside_tree():
		return
	var remote_players: Dictionary = game.get("remote_players")
	if not remote_players.has(peer_id):
		return
	var remote_actor := remote_players[peer_id] as CharacterBody3D
	if remote_actor == null or not is_instance_valid(remote_actor):
		return
	if not remote_actor.is_inside_tree() or remote_actor.is_queued_for_deletion():
		return
	remote_actor.set_meta("blocking", blocking and not bool(remote_actor.get_meta("guard_broken", false)))
	if parrying:
		remote_actor.set_meta("parry_timer", maxf(0.18, float(remote_actor.get_meta("parry_timer", 0.0))))
	if bool(remote_actor.get_meta("pounced", false)):
		remote_actor.velocity = Vector3.ZERO
		return
	remote_actor.global_position = new_position
	remote_actor.rotation.y = yaw
