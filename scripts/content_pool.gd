class_name ContentPool
extends RefCounted


static func _weapon(card_name: String, dtype: WeaponCard.DamageType, style: WeaponCard.AttackStyle, dmg: int, charges: int, rate: float) -> WeaponCard:
	var c := WeaponCard.new()
	c.card_name = card_name
	c.damage_type = dtype
	c.attack_style = style
	c.base_damage = dmg
	c.max_charges = charges
	c.fire_rate = rate
	return c


static func _charm(charm_name: String, desc: String, effect: Charm.EffectType, value: float) -> Charm:
	var c := Charm.new()
	c.charm_name = charm_name
	c.description = desc
	c.effect_type = effect
	c.value = value
	return c


static func draftable_weapons() -> Array[WeaponCard]:
	var D := WeaponCard.DamageType
	var S := WeaponCard.AttackStyle
	var out: Array[WeaponCard] = []
	out.append(_weapon("Fireball Wand", D.FIRE, S.SPREAD, 7, 5, 1.0))
	out.append(_weapon("Frost Dagger", D.COLD, S.MELEE_SLASH, 6, 7, 1.5))
	out.append(_weapon("Lightning Bolt", D.LIGHTNING, S.PROJECTILE, 9, 4, 1.0))
	out.append(_weapon("Acid Flask", D.ACID, S.SPREAD, 5, 6, 1.0))
	out.append(_weapon("Radiant Mace", D.RADIANT, S.MELEE_SLASH, 8, 5, 1.2))
	out.append(_weapon("Necrotic Scythe", D.NECROTIC, S.MELEE_SLASH, 10, 3, 1.0))
	return out


static func draftable_charms() -> Array[Charm]:
	var E := Charm.EffectType
	var out: Array[Charm] = []
	out.append(_charm("Ember Seal", "+2 damage on every hit.", E.FLAT_DMG, 2.0))
	out.append(_charm("Blood Pact", "x1.5 damage on every hit.", E.MULT_DMG, 1.5))
	out.append(_charm("Executioner's Eye", "+1 damage per enemy killed this room.", E.KILL_STACK_FLAT, 1.0))
	out.append(_charm("Twinfang", "x1.5 damage when switching damage type.", E.SWAP_MULT, 1.5))
	return out
