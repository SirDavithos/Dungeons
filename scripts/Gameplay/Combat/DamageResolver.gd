class_name DamageResolver
extends RefCounted

## Resolver único de daño. La vida es un margen pequeño; la resistencia es el
## eje defensivo. La fórmula evita que una resistencia alta vuelva inmune:
## `daño = bruto * K / (K + resistencia)`, con un suelo del 5 %.

const RESISTANCE_K: float = 10.0
const MIN_DAMAGE_RATIO: float = 0.05
const MIN_DAMAGE_ABSOLUTE: float = 0.5
const DEFAULT_BLOCK_COST_FACTOR: float = 0.8
const MIN_BLOCK_COST_FACTOR: float = 0.05

## `defense` es un diccionario para no acoplar el resolver a nodos:
## blocking, parry_active, energy, block_cost_factor, guard_broken,
## block_resistance_bonus.
static func resolve(context: DamageContext, profile: ActorCombatProfile, defense: Dictionary = {}) -> DamageResult:
	var result := DamageResult.new()
	if context == null or profile == null:
		return result
	result.raw_damage = maxf(0.0, context.raw_damage)
	result.damage_type_id = context.damage_type_id
	result.energy_before = maxf(0.0, float(defense.get("energy", 0.0)))
	result.energy_after = result.energy_before
	if result.raw_damage <= 0.0:
		return result

	var type := DamageTypeCatalog.get_effective_type(context.damage_type_id)
	var resistance := profile.get_resistance(type.id, context.extra_resistance_keys)
	var block_resistance_bonus := maxf(0.0, float(defense.get("block_resistance_bonus", 0.0)))

	# El parry efectivo es gratis y anula el golpe. Se comprueba antes del
	# bloqueo porque el jugador no puede estar en ambos estados a la vez.
	# El daño periódico no se bloquea ni se esquiva.
	if context.can_parry and not context.is_periodic and bool(defense.get("parry_active", false)) and context.direction == "Frontal":
		result.parried = true
		result.blocked = true
		result.resistance = resistance
		return result

	if (
		context.can_block
		and not context.is_periodic
		and bool(defense.get("blocking", false))
		and context.direction == "Frontal"
		and not bool(defense.get("guard_broken", false))
	):
		var cost_factor := clampf(
			float(defense.get("block_cost_factor", DEFAULT_BLOCK_COST_FACTOR)),
			MIN_BLOCK_COST_FACTOR,
			1.0
		)
		var cost := result.raw_damage * cost_factor
		var available := result.energy_before
		result.blocked = true
		result.resistance = resistance + block_resistance_bonus
		if available >= cost:
			result.energy_spent = cost
			result.energy_after = available - cost
			result.blocked_damage = result.raw_damage
			result.final_damage = 0.0
			result.damage_after_resistance = 0.0
			result.mitigated_damage = 0.0
			result.guard_broken = result.energy_after <= 0.001
			if result.guard_broken:
				result.energy_after = 0.0
			return result
		# No alcanza: se paga toda la energía y el resto pasa proporcionalmente.
		var paid_ratio := available / cost if cost > 0.0 else 0.0
		var overflow := result.raw_damage * (1.0 - paid_ratio)
		result.energy_spent = available
		result.energy_after = 0.0
		result.blocked_damage = result.raw_damage - overflow
		result.guard_broken = true
		result.damage_after_resistance = _apply_resistance(overflow, result.resistance)
		result.final_damage = result.damage_after_resistance
		result.mitigated_damage = overflow - result.final_damage
		return result

	result.resistance = resistance
	result.damage_after_resistance = _apply_resistance(result.raw_damage, resistance)
	result.final_damage = result.damage_after_resistance
	result.mitigated_damage = result.raw_damage - result.final_damage
	return result

static func _apply_resistance(raw_damage: float, resistance: float) -> float:
	var safe_resistance := maxf(0.0, resistance)
	var mitigated := raw_damage * RESISTANCE_K / (RESISTANCE_K + safe_resistance)
	var floor_damage := minf(raw_damage, maxf(MIN_DAMAGE_ABSOLUTE, raw_damage * MIN_DAMAGE_RATIO))
	return clampf(mitigated, floor_damage, raw_damage)
