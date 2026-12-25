@tool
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

const DMG_PER_LEVEL := 1
const MAX_DMG_LEVEL := 3
const SPD_STEP := 1.19 # fire rate multiplier per speed level, compounding
const MAX_SPD_LEVEL := 10
const CHARGES_PER_SPD_LEVEL := 1
const MIN_COOLDOWN := 0.1 # seconds between shots, at the fastest
const RELOAD_TIME := 0.7
const RELOAD_STEP := 0.92 # reload time multiplier per speed level
const MIN_RELOAD := 0.3

var dmg_level := 0
var spd_level := 0


func can_damage() -> bool:
	return dmg_level < MAX_DMG_LEVEL


func can_speed() -> bool:
	return spd_level < MAX_SPD_LEVEL


func upgrade_damage() -> void:
	dmg_level += 1
	base_damage += DMG_PER_LEVEL


func upgrade_speed() -> void:
	spd_level += 1
	fire_rate *= SPD_STEP
	max_charges += CHARGES_PER_SPD_LEVEL


func shot_interval() -> float:
	return maxf(1.0 / maxf(fire_rate, 0.01), MIN_COOLDOWN)


func reload_time() -> float:
	return maxf(RELOAD_TIME * pow(RELOAD_STEP, spd_level), MIN_RELOAD)


## "DMG +1 / SPD +2", or "" for a weapon that was never upgraded.
func level_text() -> String:
	var parts: PackedStringArray = []
	if dmg_level > 0:
		parts.append("DMG +%d" % dmg_level)
	if spd_level > 0:
		parts.append("SPD +%d" % spd_level)
	return " / ".join(parts)


## Name followed by its upgrade levels, for buttons and lists.
func title() -> String:
	return card_name if level_text() == "" else "%s [%s]" % [card_name, level_text()]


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
