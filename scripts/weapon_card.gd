class_name WeaponCard
extends Resource

enum DamageType { BLUDGEONING, PIERCING, SLASHING, FIRE, COLD, LIGHTNING, THUNDER, ACID, POISON, RADIANT, NECROTIC, PSYCHIC, FORCE }
enum AttackStyle { MELEE_SLASH, PROJECTILE, SPREAD }

@export var card_name: String = ""
@export var damage_type: DamageType = DamageType.BLUDGEONING
@export var attack_style: AttackStyle = AttackStyle.MELEE_SLASH
@export var base_damage: int = 1
@export var max_charges: int = 1
@export var fire_rate: float = 1.0 # shots per second
@export var sprite_name: String = "knight_sword" # frames/weapon_<sprite_name>.png


## Single source of truth for damage-type colors (projectiles, swings, HUD).
static func color_for(t: int) -> Color:
	match t:
		DamageType.BLUDGEONING: return Color(0.76, 0.66, 0.52) # warm stone
		DamageType.PIERCING: return Color(0.82, 0.85, 0.9) # silver
		DamageType.SLASHING: return Color(0.86, 0.12, 0.2) # crimson
		DamageType.FIRE: return Color(1.0, 0.36, 0.1) # orange-red
		DamageType.COLD: return Color(0.35, 0.9, 1.0) # cyan
		DamageType.LIGHTNING: return Color(1.0, 0.95, 0.2) # yellow
		DamageType.THUNDER: return Color(0.4, 0.35, 0.95) # indigo
		DamageType.ACID: return Color(0.7, 1.0, 0.2) # lime
		DamageType.POISON: return Color(0.2, 0.75, 0.25) # green
		DamageType.RADIANT: return Color(1.0, 0.82, 0.3) # gold
		DamageType.NECROTIC: return Color(0.62, 0.2, 0.9) # purple
		DamageType.PSYCHIC: return Color(1.0, 0.3, 0.8) # magenta
		DamageType.FORCE: return Color(0.2, 0.85, 0.7) # teal
	return Color.WHITE
