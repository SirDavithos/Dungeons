class_name PartySpawn
extends RefCounted

const PartyActorScene = preload("res://scenes/Gameplay/Actors/PartyActor.tscn")
const MAX_LOBBY_ALLIES: int = 3

var game: Node3D
var default_move_speed: float = 5.5
var no_shield_block_cost_factor: float = 0.5

func setup(owner: Node3D, fallback_move_speed: float, fallback_block_cost_factor: float) -> void:
	game = owner
	default_move_speed = fallback_move_speed
	no_shield_block_cost_factor = fallback_block_cost_factor

func tint_actor(actor: CharacterBody3D, color: Color) -> void:
	var body_mesh := actor.get_node("BodyMesh") as MeshInstance3D
	(body_mesh.material_override as StandardMaterial3D).albedo_color = color
	for part in actor.get_node("FacingIndicator").get_children():
		var mesh := part as MeshInstance3D
		if mesh == null:
			continue
		var material := mesh.material_override as StandardMaterial3D
		material.albedo_color = color
		material.emission = color

func spawn_player() -> void:
	var player := game.get("player") as CharacterBody3D
	# Eliminar cualquier jugador existente antes de crear uno nuevo
	if player != null and is_instance_valid(player):
		player.queue_free()
		game.set("player", null)
		player = null

	player = PartyActorScene.instantiate() as CharacterBody3D
	player.name = "Player"
	var spawn_marker := game.get_node_or_null("PlayerSpawn") as Marker3D
	if spawn_marker != null:
		player.position = spawn_marker.position
	else:
		player.position = Vector3(0.0, 1.2, 5.0)
	player.set_meta("alive", true)
	player.set_meta("ally", true)
	player.set_meta("downed", false)
	player.set_meta("critical", false)
	player.set_meta("dead", false)
	player.set_meta("fall_count", 0)
	player.set_meta("health", float(game.get("player_health")))
	player.set_meta("max_health", float(game.get("player_max_health")))
	player.set_meta("last_safe_position", player.position)

	var character_data: Dictionary = game.call("_get_selected_character_data")
	player.set_meta("character_data", character_data.duplicate(true))
	player.set_meta("character_name", str(character_data.get("name", "Player")))
	player.set_meta("display_name", str(game.call("_local_player_display_name")))
	player.set_meta("archetype", str(character_data.get("archetype", "físico")).to_lower())
	var player_color = Color(0.2, 0.7, 1.0)
	var player_scale = get_character_visual_scale(character_data)
	if not character_data.is_empty():
		if character_data.has("color"):
			player_color = character_data["color"]
		if character_data.has("scale"):
			player_scale = character_data["scale"]
	player.set_meta("body_color", player_color)

	tint_actor(player, player_color)
	(player.get_node("BodyMesh") as MeshInstance3D).scale = player_scale
	player.get_node("HealthBar").visible = false
	player.set_meta("weapon_visual", player.get_node("WeaponColorCube") as MeshInstance3D)

	game.set("player", player)
	game.add_child(player)
	game.call("_update_player_equipment_visuals")
	game.call("_update_player_visual_state")
	game.call("_update_weapon_visual")
	var controller = game.get_node_or_null("/root/InventoryController")
	if controller != null and not controller.inventory_changed.is_connected(Callable(game, "_on_inventory_changed")):
		controller.inventory_changed.connect(Callable(game, "_on_inventory_changed"))

func get_character_visual_scale(character_data: Dictionary) -> Vector3:
	if character_data.has("scale"):
		return character_data["scale"]
	match str(character_data.get("race", "humano")):
		"elfo":
			return Vector3(1.25, 1.25, 1.25)
		"enano":
			return Vector3(0.8, 0.8, 0.8)
		_:
			return Vector3.ONE

# Formación compacta: el pasillo de Gharok mide 8 unidades de ancho, así que
# los aliados no pueden aparecer en fila hacia un lateral.
func spawn_offset(party_slot: int) -> Vector3:
	match party_slot:
		1:
			return Vector3(-1.5, 0.0, 0.0)
		2:
			return Vector3(1.5, 0.0, 0.0)
		3:
			return Vector3(0.0, 0.0, 1.5)
		_:
			return Vector3(0.0, 0.0, -1.5)

func spawn_lobby_bots() -> void:
	var allied_bots: Array[CharacterBody3D] = game.get("allied_bots")
	for bot in allied_bots:
		if bot != null and is_instance_valid(bot):
			bot.queue_free()
	allied_bots.clear()

	var game_state = game.get_node_or_null("/root/GameState")
	if game_state == null:
		return
	var manager = game.get_node_or_null("/root/CharacterManager")
	if manager == null:
		return
	var room_manager = game.get_node_or_null("/root/RoomManager")
	var network_session: bool = bool(game.call("_is_network_game"))
	# Los clientes no simulan a los aliados del anfitrión: sus posiciones y su
	# combate son autoritativos del host, así que aquí no se crean bots.
	if network_session and not bool(game.call("_is_network_server")):
		return
	var player := game.get("player") as CharacterBody3D
	var bot_entries: Array[Dictionary] = []
	if network_session:
		bot_entries = room_manager.get_party_bot_profiles()
	else:
		for bot_slot_index in range(game_state.lobby_bot_slots.size()):
			var source_slot := int(game_state.lobby_bot_slots[bot_slot_index])
			var bot_data = manager.get_character(source_slot)
			if bot_data == null:
				continue
			bot_entries.append({
				"party_slot": bot_slot_index + 1,
				"source_slot": source_slot,
				"character_data": bot_data,
			})

	var spawned_character_slots: Array[int] = []
	for bot_entry in bot_entries:
		var source_slot := int(bot_entry.get("source_slot", -1))
		var party_slot_index := int(bot_entry.get("party_slot", -1))
		var bot_data: Dictionary = bot_entry.get("character_data", {})
		if bot_data.is_empty():
			continue
		# Solo el anfitrión (o el modo local) llega aquí, y en ambos casos
		# `source_slot` apunta a un perfil de esta máquina: es la fuente de
		# verdad del equipo y los talentos actuales. El snapshot del lobby ya
		# trae los bonus aplicados y volver a aplicarlos los duplicaría.
		if source_slot >= 0 and source_slot < manager.MAX_SLOTS:
			var current_profile = manager.get_character(source_slot)
			if current_profile is Dictionary:
				bot_data = current_profile
		if not network_session and (source_slot < 0 or source_slot >= manager.MAX_SLOTS):
			continue
		if (not network_session and source_slot == game_state.selected_character_slot) or source_slot in spawned_character_slots:
			continue
		if spawned_character_slots.size() >= MAX_LOBBY_ALLIES:
			continue
		spawned_character_slots.append(source_slot)
		var ally = PartyActorScene.instantiate() as CharacterBody3D
		ally.name = "LobbyBot_%d" % party_slot_index
		ally.position = player.position + spawn_offset(party_slot_index)
		ally.set_meta("alive", true)
		ally.set_meta("ally", true)
		ally.set_meta("downed", false)
		ally.set_meta("critical", false)
		ally.set_meta("dead", false)
		ally.set_meta("fall_count", 0)
		ally.set_meta("bot_slot", source_slot)
		ally.set_meta("party_slot", party_slot_index)
		var bot_effective := TalentCatalog.effective_stats(bot_data)
		var bot_equipped := build_bot_equipment(bot_data)
		ally.set_meta("display_name", str(game.call("_party_bot_display_name", bot_data, party_slot_index)))
		ally.set_meta("health", float(bot_effective.get("max_health", 100.0)))
		ally.set_meta("max_health", float(bot_effective.get("max_health", 100.0)))
		ally.set_meta("damage", float(bot_effective.get("power", 10.0)) * 0.2)
		ally.set_meta("move_speed", default_move_speed)
		ally.set_meta("attack_cooldown", 0.0)
		ally.set_meta("blocking", false)
		var bot_archetype := str(bot_data.get("archetype", "físico")).to_lower()
		var bot_max_mana := float(bot_effective.get("max_mana", 0.0))
		var bot_max_energy := float(bot_effective.get("max_energy", 100.0))
		ally.set_meta("archetype", bot_archetype)
		ally.set_meta("resource_kind", "mana" if bot_archetype in ["mágico", "magical"] else "energy")
		ally.set_meta("max_mana", bot_max_mana)
		ally.set_meta("mana", clampf(float(bot_effective.get("mana", bot_max_mana)), 0.0, bot_max_mana))
		ally.set_meta("max_energy", bot_max_energy)
		ally.set_meta("energy", clampf(float(bot_effective.get("energy", bot_max_energy)), 0.0, bot_max_energy))
		ally.set_meta("mana_regen_delay", 0.0)
		ally.set_meta("energy_regen_delay", 0.0)
		var ranged_weapon: ItemInstance = null
		var melee_weapon: ItemInstance = null
		var equipped_shield: ItemInstance = null
		var seen_equipment: Array[ItemInstance] = []
		for bot_item in bot_equipped.values():
			var bot_weapon := bot_item as ItemInstance
			if bot_weapon == null or bot_weapon in seen_equipment:
				continue
			seen_equipment.append(bot_weapon)
			if bot_weapon.get_attack_mode() in ["bow", "arcane_focus"] and ranged_weapon == null:
				ranged_weapon = bot_weapon
			elif bot_weapon.get_item_type() == ItemDefinition.TYPE_SHIELD and equipped_shield == null:
				equipped_shield = bot_weapon
			elif bot_weapon.get_item_type() == ItemDefinition.TYPE_WEAPON and melee_weapon == null:
				melee_weapon = bot_weapon
		ally.set_meta("ranged_weapon", ranged_weapon)
		ally.set_meta("melee_weapon", melee_weapon)
		ally.set_meta("block_cost_factor", equipped_shield.get_block_cost_factor() if equipped_shield != null else no_shield_block_cost_factor)
		ally.set_meta("guard_broken", false)
		var bot_color = bot_data.get("color", Color(0.2, 0.7, 1.0))
		tint_actor(ally, bot_color)
		(ally.get_node("BodyMesh") as MeshInstance3D).scale = get_character_visual_scale(bot_data)
		ally.get_node("HealthBar").visible = true
		ally.set_meta("body_color", bot_color)
		game.call("_update_ally_health_bar", ally)
		game.add_child(ally)
		ally.set_meta("last_safe_position", player.global_position)
		var game_visuals = game.get("game_visuals")
		if game_visuals != null:
			game_visuals.call("update_player_equipment_visuals", ally, bot_equipped)
		ally.set_meta("bot_equipped", bot_equipped)
		allied_bots.append(ally)

## Prefiere el equipo guardado del perfil (gestionado desde el lobby) y cae al
## kit de la raíz cuando el personaje aún no tiene inventario.
func build_bot_equipment(bot_data: Dictionary) -> Dictionary:
	var saved_inventory = bot_data.get("inventory_state", {})
	if saved_inventory is Dictionary and not saved_inventory.is_empty():
		var inventory := InventorySystem.new()
		if inventory.load_save_data(saved_inventory):
			var equipped_items: Dictionary = {}
			for slot_name in InventorySystem.EQUIPMENT_SLOTS:
				var item := inventory.equipped.get(slot_name) as ItemInstance
				if item != null:
					equipped_items[slot_name] = item
			return equipped_items
	var kit_path := str(bot_data.get("starting_kit_path", ""))
	if kit_path.is_empty() or not ResourceLoader.exists(kit_path):
		return {}
	var kit := ResourceLoader.load(kit_path) as StartingKit
	if kit == null:
		return {}
	var kit_inventory := InventorySystem.new(kit)
	var kit_equipped_items: Dictionary = {}
	for slot_name in InventorySystem.EQUIPMENT_SLOTS:
		var item := kit_inventory.equipped.get(slot_name) as ItemInstance
		if item != null:
			kit_equipped_items[slot_name] = item
	return kit_equipped_items

func sync_network_players() -> void:
	var room_manager = game.get_node_or_null("/root/RoomManager")
	var player := game.get("player") as CharacterBody3D
	if player == null:
		return
	var api: MultiplayerAPI = game.call("_network_api")
	if api == null:
		return
	prune_invalid_allies()
	var remote_players: Dictionary = game.get("remote_players")
	var allied_bots: Array[CharacterBody3D] = game.get("allied_bots")
	var remote_inventories: Dictionary = game.get("remote_inventories")
	var network_attack_times: Dictionary = game.get("network_attack_times")
	var network_push_times: Dictionary = game.get("network_push_times")
	var network_parry_times: Dictionary = game.get("network_parry_times")
	var local_peer_id := api.get_unique_id()
	var active_peer_ids: Array[int] = []
	if bool(game.call("_is_network_game")):
		for player_info in room_manager.room_players:
			var peer_id := int(player_info.get("peer_id", -1))
			if peer_id == local_peer_id:
				continue
			active_peer_ids.append(peer_id)
			var remote_actor_valid: bool = remote_players.has(peer_id) and is_instance_valid(remote_players[peer_id])
			if not remote_actor_valid:
				var character_data: Dictionary = player_info.get("character_data", {})
				if character_data.is_empty():
					continue
				spawn_remote_player(peer_id, player_info, character_data)
			elif is_instance_valid(remote_players[peer_id]):
				var remote_actor := remote_players[peer_id] as CharacterBody3D
				# El nombre visible lo fija la instantánea de party del
				# anfitrión; aquí solo se actualiza la referencia del roster.
				remote_actor.set_meta("player_name", str(player_info.get("name", tr("UI_PLAYER"))))
	for peer_id in remote_players.keys():
		if int(peer_id) in active_peer_ids:
			continue
		var remote_actor := remote_players[peer_id] as CharacterBody3D
		if is_instance_valid(remote_actor):
			allied_bots.erase(remote_actor)
			remote_actor.queue_free()
		remote_players.erase(peer_id)
		remote_inventories.erase(peer_id)
		network_attack_times.erase(peer_id)
		network_push_times.erase(peer_id)
		network_parry_times.erase(peer_id)

func prune_invalid_allies() -> void:
	var allied_bots: Array[CharacterBody3D] = game.get("allied_bots")
	for index in range(allied_bots.size() - 1, -1, -1):
		var ally := allied_bots[index]
		if ally == null or not is_instance_valid(ally):
			allied_bots.remove_at(index)

func spawn_remote_player(peer_id: int, player_info: Dictionary, character_data: Dictionary) -> void:
	var player := game.get("player") as CharacterBody3D
	var party_slot := int(player_info.get("party_slot", 1))
	var remote_actor := PartyActorScene.instantiate() as CharacterBody3D
	remote_actor.name = "RemotePlayer_%d" % peer_id
	remote_actor.position = player.position + spawn_offset(party_slot)
	remote_actor.set_meta("alive", true)
	remote_actor.set_meta("ally", true)
	remote_actor.set_meta("network_player", true)
	remote_actor.set_meta("peer_id", peer_id)
	remote_actor.set_meta("player_name", str(player_info.get("name", tr("UI_PLAYER"))))
	remote_actor.set_meta("display_name", str(player_info.get("name", tr("UI_PLAYER"))))
	remote_actor.set_meta("downed", false)
	remote_actor.set_meta("critical", false)
	remote_actor.set_meta("dead", false)
	remote_actor.set_meta("fall_count", 0)
	var remote_stats: Dictionary = TalentCatalog.effective_stats(character_data)
	var remote_talent_bonuses: Dictionary = TalentCatalog.get_bonuses(character_data.get("unlocked_talents", []))
	var remote_max_health := float(remote_stats.get("max_health", 100.0))
	remote_actor.set_meta("health", remote_max_health)
	remote_actor.set_meta("max_health", remote_max_health)
	remote_actor.set_meta("resistance", float(remote_stats.get("resistance", 0.0)))
	remote_actor.set_meta("resistances", character_data.get("resistances", {}).duplicate(true))
	remote_actor.set_meta("attack_power", float(remote_stats.get("power", 10.0)) * 0.2)
	remote_actor.set_meta("talent_bonuses", remote_talent_bonuses)
	remote_actor.set_meta("attack_cooldown", 0.0)
	remote_actor.set_meta("blocking", false)
	remote_actor.set_meta("parry_timer", 0.0)
	remote_actor.set_meta("guard_broken", false)
	remote_actor.set_meta("temporary_power_bonus", 0.0)
	remote_actor.set_meta("temporary_speed_bonus", 0.0)
	remote_actor.set_meta("temporary_buff_time", 0.0)
	var remote_archetype := str(character_data.get("archetype", "físico")).to_lower()
	remote_actor.set_meta("archetype", remote_archetype)
	remote_actor.set_meta("learned_abilities", TalentCatalog.get_learned_abilities(character_data))
	remote_actor.set_meta("assigned_abilities", TalentCatalog.sanitize_assigned_abilities(character_data))
	var remote_max_mana := float(remote_stats.get("max_mana", 0.0))
	var remote_max_energy := float(remote_stats.get("max_energy", 100.0))
	remote_actor.set_meta("resource_kind", "mana" if remote_archetype in ["mágico", "magical"] else "energy")
	remote_actor.set_meta("max_mana", remote_max_mana)
	remote_actor.set_meta("mana", clampf(float(character_data.get("mana", remote_max_mana)), 0.0, remote_max_mana))
	remote_actor.set_meta("max_energy", remote_max_energy)
	remote_actor.set_meta("energy", clampf(float(character_data.get("energy", remote_max_energy)), 0.0, remote_max_energy))

	var player_color: Color = character_data.get("color", Color(0.2, 0.7, 1.0))
	tint_actor(remote_actor, player_color)
	(remote_actor.get_node("BodyMesh") as MeshInstance3D).scale = get_character_visual_scale(character_data)
	remote_actor.get_node("HealthBar").visible = true
	remote_actor.set_meta("body_color", player_color)
	game.call("_update_ally_health_bar", remote_actor)

	game.add_child(remote_actor)
	remote_actor.set_meta("last_safe_position", player.global_position)
	var remote_players: Dictionary = game.get("remote_players")
	var allied_bots: Array[CharacterBody3D] = game.get("allied_bots")
	remote_players[peer_id] = remote_actor
	allied_bots.append(remote_actor)
	var room_manager = game.get_node_or_null("/root/RoomManager")
	if bool(game.call("_is_network_server")) and room_manager != null:
		var saved_inventory: InventorySystem = room_manager.get_authoritative_inventory(peer_id)
		if saved_inventory != null:
			var remote_inventories: Dictionary = game.get("remote_inventories")
			remote_inventories[peer_id] = saved_inventory
	var equipment = game.get("equipment")
	if equipment != null:
		equipment.call("update_remote_actor_equipment", remote_actor)
