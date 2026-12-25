class_name ContentPool
extends RefCounted


static func _weapon(card_name: String, dtype: WeaponCard.DamageType, style: WeaponCard.AttackStyle, dmg: int, charges: int, rate: float, sprite_name: String) -> WeaponCard:
	var c := WeaponCard.new()
	c.card_name = card_name
	c.damage_type = dtype
	c.attack_style = style
	c.base_damage = dmg
	c.max_charges = charges
	c.fire_rate = rate
	c.sprite_name = sprite_name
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
	out.append(_weapon("Club", D.BLUDGEONING, S.MELEE_SLASH, 8, 5, 0.9, "baton_with_spikes"))
	out.append(_weapon("Fireball Wand", D.FIRE, S.SPREAD, 7, 5, 1.0, "red_magic_staff"))
	out.append(_weapon("Frost Dagger", D.COLD, S.MELEE_SLASH, 6, 7, 1.5, "knife"))
	out.append(_weapon("Lightning Bolt", D.LIGHTNING, S.PROJECTILE, 9, 4, 1.0, "spear"))
	out.append(_weapon("Acid Flask", D.ACID, S.SPREAD, 5, 6, 1.0, "green_magic_staff"))
	out.append(_weapon("Radiant Mace", D.RADIANT, S.MELEE_SLASH, 8, 5, 1.2, "mace"))
	out.append(_weapon("Necrotic Scythe", D.NECROTIC, S.MELEE_SLASH, 10, 3, 1.0, "double_axe"))
	out.append(_weapon("Thunder Maul", D.THUNDER, S.MELEE_SLASH, 11, 3, 0.7, "big_hammer"))
	out.append(_weapon("Venom Needle", D.POISON, S.PROJECTILE, 5, 8, 1.8, "arrow"))
	out.append(_weapon("Mind Blade", D.PSYCHIC, S.MELEE_SLASH, 7, 6, 1.3, "katana"))
	out.append(_weapon("Force Orb", D.FORCE, S.SPREAD, 6, 5, 1.0, "golden_sword"))
	return out


static func draftable_charms() -> Array[Charm]:
	var E := Charm.EffectType
	var out: Array[Charm] = []
	out.append(_charm("Ember Seal", "+2 damage on every hit.", E.FLAT_DMG, 2.0))
	out.append(_charm("Blood Pact", "x1.5 damage on every hit.", E.MULT_DMG, 1.5))
	out.append(_charm("Executioner's Eye", "+1 damage per enemy killed this room.", E.KILL_STACK_FLAT, 1.0))
	out.append(_charm("Twinfang", "x1.5 damage when switching damage type.", E.SWAP_MULT, 1.5))
	out.append(_charm("Iron Band", "+1 damage on every hit.", E.FLAT_DMG, 1.0))
	out.append(_charm("Titan Knuckle", "+3 damage on every hit.", E.FLAT_DMG, 3.0))
	out.append(_charm("Arcane Prism", "x1.25 damage on every hit.", E.MULT_DMG, 1.25))
	out.append(_charm("Last Rites", "+8 damage on your last shot with a card.", E.LAST_SHOT_FLAT, 8.0))
	out.append(_charm("Chromatic Eye", "x1.75 damage when switching damage type.", E.SWAP_MULT, 1.75))
	out.append(_charm("Trophy Skull", "+2 damage per enemy killed this room.", E.KILL_STACK_FLAT, 2.0))
	return out
