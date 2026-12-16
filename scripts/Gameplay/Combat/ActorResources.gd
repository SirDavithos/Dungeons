class_name ActorResources
extends RefCounted

const RESOURCE_REGEN_DELAY: float = 2.0
const MANA_REGEN_PER_SECOND: float = 10.0
const ENERGY_REGEN_PER_SECOND: float = 10.0

var game: Node3D

func setup(owner: Node3D) -> void:
	game = owner

func update_player(delta: float) -> void:
	var player := game.get("player") as CharacterBody3D
	if player == null or not is_instance_valid(player):
		return
	if player.get_meta("downed", false) or player.get_meta("dead", false):
		return
	var mana_delay := maxf(0.0, float(game.get("player_mana_regen_delay")) - delta)
	game.set("player_mana_regen_delay", mana_delay)
	var energy_delay := maxf(0.0, float(game.get("player_energy_regen_delay")) - delta)
	game.set("player_energy_regen_delay", energy_delay)
	var mana := float(game.get("player_mana"))
	var max_mana := float(game.get("player_max_mana"))
	if mana_delay <= 0.0 and mana < max_mana:
		game.set("player_mana", minf(max_mana, mana + MANA_REGEN_PER_SECOND * delta))
	var energy := float(game.get("player_energy"))
	var max_energy := float(game.get("player_max_energy"))
	if energy_delay <= 0.0 and energy < max_energy:
		energy = minf(max_energy, energy + ENERGY_REGEN_PER_SECOND * delta)
		game.set("player_energy", energy)
		if bool(game.get("player_guard_broken")) and energy >= max_energy - 0.001:
			game.set("player_guard_broken", false)
			game.set("player_energy", max_energy)
	if bool(game.get("player_guard_broken")) and float(game.get("player_energy")) < 0.0:
		game.set("player_energy", 0.0)

func update_actor(actor: CharacterBody3D, delta: float) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if actor.get_meta("downed", false) or actor.get_meta("dead", false):
		return
	var mana_delay := maxf(0.0, float(actor.get_meta("mana_regen_delay", 0.0)) - delta)
	actor.set_meta("mana_regen_delay", mana_delay)
	var mana := float(actor.get_meta("mana", 0.0))
	var max_mana := float(actor.get_meta("max_mana", 0.0))
	if mana_delay <= 0.0 and mana < max_mana:
		actor.set_meta("mana", minf(max_mana, mana + MANA_REGEN_PER_SECOND * delta))
	var buff_time := maxf(0.0, float(actor.get_meta("temporary_buff_time", 0.0)) - delta)
	actor.set_meta("temporary_buff_time", buff_time)
	if buff_time <= 0.0:
		actor.set_meta("temporary_power_bonus", 0.0)
		actor.set_meta("temporary_speed_bonus", 0.0)
	var energy_delay := maxf(0.0, float(actor.get_meta("energy_regen_delay", 0.0)) - delta)
	actor.set_meta("energy_regen_delay", energy_delay)
	var energy := float(actor.get_meta("energy", 0.0))
	var max_energy := float(actor.get_meta("max_energy", 0.0))
	if energy_delay <= 0.0 and energy < max_energy:
		energy = minf(max_energy, energy + ENERGY_REGEN_PER_SECOND * delta)
		actor.set_meta("energy", energy)
		if bool(actor.get_meta("guard_broken", false)) and energy >= max_energy - 0.001:
			actor.set_meta("guard_broken", false)
			actor.set_meta("energy", max_energy)

func notify_spent(actor: CharacterBody3D, resource_kind: String) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if actor == game.get("player"):
		if resource_kind == "mana":
			game.set("player_mana_regen_delay", RESOURCE_REGEN_DELAY)
		elif resource_kind == "energy":
			game.set("player_energy_regen_delay", RESOURCE_REGEN_DELAY)
		return
	actor.set_meta("%s_regen_delay" % resource_kind, RESOURCE_REGEN_DELAY)

func apply_consumable_effect(item: ItemInstance) -> bool:
	var player := game.get("player") as CharacterBody3D
	if player == null or player.get_meta("downed", false) or player.get_meta("dead", false):
		return false
	var effect := item.get_effect()
	if effect == null:
		return false
	var applied := false
	if effect.heal > 0.0 and float(game.get("player_health")) < float(game.get("player_max_health")):
		game.call("_heal_party_member", player, effect.heal)
		applied = true
	var resource_kind := str(game.get("player_resource_kind"))
	if effect.mana > 0.0 and resource_kind == "mana":
		var mana := float(game.get("player_mana"))
		var max_mana := float(game.get("player_max_mana"))
		if mana < max_mana:
			game.set("player_mana", minf(max_mana, mana + effect.mana))
			applied = true
	if effect.energy > 0.0 and resource_kind == "energy":
		var energy := float(game.get("player_energy"))
		var max_energy := float(game.get("player_max_energy"))
		if energy < max_energy:
			game.set("player_energy", minf(max_energy, energy + effect.energy))
			applied = true
	if effect.power > 0.0 or effect.agility > 0.0:
		game.set("temporary_power_bonus", effect.power)
		game.set("temporary_speed_bonus", effect.agility * 0.15)
		var buff_time := effect.duration
		game.set("temporary_buff_time", buff_time)
		var status_label := game.get("status_label") as Label
		if status_label != null:
			status_label.text = tr("UI_TEMPORARY_EFFECT_ACTIVE") % [
				game.call("_localized_item_name", item),
				buff_time,
			]
		applied = true
	return applied

func apply_remote_consumable_effect(actor: CharacterBody3D, item: ItemInstance) -> bool:
	var effect := item.get_effect()
	if effect == null or actor == null or actor.get_meta("downed", false) or actor.get_meta("dead", false):
		return false
	var applied := false
	var health := float(actor.get_meta("health", 0.0))
	var max_health := float(actor.get_meta("max_health", 0.0))
	if effect.heal > 0.0 and health < max_health:
		game.call("_apply_party_member_heal", actor, effect.heal)
		applied = true
	var resource_kind := str(actor.get_meta("resource_kind", "energy"))
	if effect.mana > 0.0 and resource_kind == "mana":
		var mana := float(actor.get_meta("mana", 0.0))
		var max_mana := float(actor.get_meta("max_mana", 0.0))
		if mana < max_mana:
			actor.set_meta("mana", minf(max_mana, mana + effect.mana))
			applied = true
	if effect.energy > 0.0 and resource_kind == "energy":
		var energy := float(actor.get_meta("energy", 0.0))
		var max_energy := float(actor.get_meta("max_energy", 0.0))
		if energy < max_energy:
			actor.set_meta("energy", minf(max_energy, energy + effect.energy))
			applied = true
	if effect.power > 0.0 or effect.agility > 0.0:
		actor.set_meta("temporary_power_bonus", effect.power)
		actor.set_meta("temporary_speed_bonus", effect.agility * 0.15)
		actor.set_meta("temporary_buff_time", effect.duration)
		applied = true
	return applied
