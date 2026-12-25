class_name DamageCalc
extends RefCounted

## charms: Array of Charm, applied left to right (max 5).
## ctx keys: is_last_shot, swapped_type, room_kills, resistances, vulnerabilities.
## Also reports, for the feedback effects, which charm slots fired and their total multiplier.
static func calculate(base_damage: int, damage_type: int, charms: Array, ctx: Dictionary) -> Dictionary:
	var dmg := float(base_damage)
	var boosted := false
	var fired: Array[int] = []
	for i in mini(charms.size(), Charm.MAX):
		var c: Charm = charms[i]
		var before := dmg
		match c.effect_type:
			Charm.EffectType.FLAT_DMG:
				dmg += c.value
				boosted = true
			Charm.EffectType.MULT_DMG:
				dmg *= c.value
				boosted = true
			Charm.EffectType.LAST_SHOT_FLAT:
				if ctx.get("is_last_shot", false):
					dmg += c.value
					boosted = true
			Charm.EffectType.SWAP_MULT:
				if ctx.get("swapped_type", false):
					dmg *= c.value
					boosted = true
			Charm.EffectType.KILL_STACK_FLAT:
				var kills := int(ctx.get("room_kills", 0))
				if kills > 0:
					dmg += c.value * kills
					boosted = true
		if dmg != before:
			fired.append(i)
	var charm_ratio := dmg / maxf(base_damage, 1.0)

	var was_vuln := false
	var was_resisted := false
	var vul: Array = ctx.get("vulnerabilities", [])
	var res: Array = ctx.get("resistances", [])
	if vul.has(damage_type):
		dmg *= 2.0
		was_vuln = true
	elif res.has(damage_type):
		dmg *= 0.5
		was_resisted = true

	return {
		"final_damage": maxi(1, int(floor(dmg))),
		"was_boosted": boosted,
		"was_vuln": was_vuln,
		"was_resisted": was_resisted,
		"charms_fired": fired,
		"charm_ratio": charm_ratio,
	}
