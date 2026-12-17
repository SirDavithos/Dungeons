class_name ActorEquipment
extends RefCounted

var game: Node3D
var no_shield_block_cost_factor: float = 0.5

func setup(owner: Node3D, default_block_cost_factor: float) -> void:
	game = owner
	no_shield_block_cost_factor = default_block_cost_factor

func update_player_block_cost_factor() -> void:
	var shield := get_equipped_shield()
	if shield != null and not shield.is_broken():
		game.set("player_block_cost_factor", clampf(shield.get_block_cost_factor(), 0.05, 1.0))
		return
	game.set("player_block_cost_factor", no_shield_block_cost_factor)

func get_equipped_shield() -> ItemInstance:
	if not game.is_inside_tree():
		return null
	var controller = game.get_node_or_null("/root/InventoryController")
	if controller == null:
		return null
	var equipped = controller.get_inventory_system().equipped
	for slot_name in equipped.keys():
		var item := equipped[slot_name] as ItemInstance
		if item == null:
			continue
		if item.get_item_type() == ItemDefinition.TYPE_SHIELD:
			return item
	return null

func get_player_equipped_dict() -> Dictionary:
	if not game.is_inside_tree():
		return {}
	var controller = game.get_node_or_null("/root/InventoryController")
	if controller == null:
		return {}
	return controller.get_inventory_system().equipped.duplicate(true)

func get_player_combat_profile() -> ActorCombatProfile:
	var data: Dictionary = game.call("_get_selected_character_data")
	var profile := ActorCombatProfile.from_character(data, get_player_equipped_dict())
	profile.source_label = str(game.call("_local_player_display_name"))
	_apply_mage_shield_bonus(profile, game.get("player") as CharacterBody3D)
	return profile

## Escudo de mago activo: suma resistencia a cada tipo físico mientras dura
## la barrera (esos tipos no comparten clave de resistencia común).
func _apply_mage_shield_bonus(profile: ActorCombatProfile, actor: CharacterBody3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	var bonus := float(actor.get_meta("mage_shield_bonus", 0.0))
	if float(actor.get_meta("mage_shield_timer", 0.0)) <= 0.0 or bonus <= 0.0:
		return
	for type in DamageTypeCatalog.get_all_types():
		if type.category == "physical":
			profile.add_resistance(type.id, bonus)

func get_bot_equipped_dict(bot: CharacterBody3D) -> Dictionary:
	if bot == null:
		var empty_dict: Dictionary = {}
		return empty_dict
	if bot.get_meta("network_player", false):
		var remote_inventories: Dictionary = game.get("remote_inventories")
		var remote_system := remote_inventories.get(int(bot.get_meta("peer_id", -1))) as InventorySystem
		return remote_system.equipped if remote_system != null else {}
	if not bot.has_meta("bot_equipped"):
		var missing_equipment: Dictionary = {}
		return missing_equipment
	var equipped_value = bot.get_meta("bot_equipped")
	if equipped_value is Dictionary:
		return equipped_value
	var empty_dict2: Dictionary = {}
	return empty_dict2

func get_actor_combat_profile(actor: CharacterBody3D) -> ActorCombatProfile:
	if actor == null:
		var p := ActorCombatProfile.new()
		return p
	if actor == game.get("player"):
		return get_player_combat_profile()
	var equipped := get_bot_equipped_dict(actor)
	if equipped.is_empty():
		var enemy_equipped = actor.get_meta("enemy_equipped", {})
		if enemy_equipped is Dictionary:
			equipped = enemy_equipped
	var profile := ActorCombatProfile.from_actor_metas(actor)
	if not equipped.is_empty():
		profile.add_equipment(equipped)
	if actor.get_meta("ally", false) and not actor.get_meta("network_player", false):
		var bot_data = actor.get_meta("character_data", {})
		if bot_data is Dictionary and not bot_data.is_empty():
			var bot_profile := ActorCombatProfile.from_character(bot_data, equipped)
			bot_profile.base_resistance = profile.base_resistance
			bot_profile.armor = profile.armor
			bot_profile.resistances = profile.resistances
			bot_profile.protection = profile.protection
			profile = bot_profile
	_apply_mage_shield_bonus(profile, actor)
	return profile

func update_remote_actor_equipment(actor: CharacterBody3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	var remote_inventories: Dictionary = game.get("remote_inventories")
	var system := remote_inventories.get(int(actor.get_meta("peer_id", -1))) as InventorySystem
	if system == null:
		return
	var block_cost_factor := no_shield_block_cost_factor
	for entry in system.equipped.values():
		var item := entry as ItemInstance
		if item != null and item.get_item_type() == ItemDefinition.TYPE_SHIELD and not item.is_broken():
			block_cost_factor = clampf(item.get_block_cost_factor(), 0.05, 1.0)
			break
	actor.set_meta("block_cost_factor", block_cost_factor)

func degrade_actor_equipment(actor: CharacterBody3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	var remote_inventories: Dictionary = game.get("remote_inventories")
	var system: InventorySystem
	if actor.get_meta("network_player", false):
		system = remote_inventories.get(int(actor.get_meta("peer_id", -1))) as InventorySystem
	elif actor == game.get("player"):
		system = game.call("_local_inventory_system") as InventorySystem
	if system == null:
		return
	var degraded: Array[ItemInstance] = []
	for item_value in system.equipped.values():
		var item := item_value as ItemInstance
		if item != null and item.get_item_type() in ["armor", "shield"] and not degraded.has(item):
			degrade_item(item)
			degraded.append(item)
	if system.destroy_broken_items() > 0 and actor == game.get("player"):
		game.call("_notify_inventory_changed")
	if actor.get_meta("network_player", false):
		update_remote_actor_equipment(actor)
		game.call("_send_authoritative_inventory", int(actor.get_meta("peer_id", -1)))

func degrade_equipped_armor() -> void:
	if not game.is_inside_tree():
		return
	var controller = game.get_node_or_null("/root/InventoryController")
	if controller == null:
		return
	var degraded_items: Array[ItemInstance] = []
	for entry in controller.get_inventory_system().equipped.values():
		var item := entry as ItemInstance
		if item != null and item.get_item_type() in ["armor", "shield"] and not degraded_items.has(item):
			degrade_item(item)
			degraded_items.append(item)
	if controller.get_inventory_system().destroy_broken_items() > 0:
		game.call("_notify_inventory_changed")

func degrade_item(item: ItemInstance) -> void:
	if item == null:
		return
	item.degrade()

func build_player_defense() -> Dictionary:
	update_player_block_cost_factor()
	var defense := {
		"blocking": bool(game.get("player_blocking")) and not bool(game.get("player_guard_broken")),
		"parry_active": float(game.get("player_parry_timer")) > 0.0,
		"energy": float(game.get("player_energy")),
		"block_cost_factor": float(game.get("player_block_cost_factor")),
		"guard_broken": bool(game.get("player_guard_broken")),
		"block_resistance_bonus": 0.0,
	}
	# Los magos usan energía oculta con la misma lógica que el físico.
	return defense

func build_actor_defense(actor: CharacterBody3D) -> Dictionary:
	if actor == null:
		var empty: Dictionary = {}
		return empty
	if actor == game.get("player"):
		return build_player_defense()
	var defense := {
		"blocking": bool(actor.get_meta("blocking", false)) and not bool(actor.get_meta("guard_broken", false)),
		"parry_active": float(actor.get_meta("parry_timer", 0.0)) > 0.0,
		"energy": float(actor.get_meta("energy", 0.0)),
		"block_cost_factor": float(actor.get_meta("block_cost_factor", no_shield_block_cost_factor)),
		"guard_broken": bool(actor.get_meta("guard_broken", false)),
		"block_resistance_bonus": 0.0,
	}
	return defense
