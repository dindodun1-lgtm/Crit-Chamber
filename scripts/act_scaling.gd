@tool
extends RefCounted
## Per-act difficulty and reward scaling, all in one place. Act 1 is unscaled.

const FINAL_ACT := 3 # clearing it is a victory; play can continue endlessly
const ENEMY_HP := 1.45 # compounding, per act
const BOSS_HP := 1.6
const GOLD := 0.25 # extra share of the Act 1 amount, per act
const GROWTH := 1.5 # enemies, per fight room within an act
const WAVE_LIMIT := 8 # enemies per wave; bigger rooms arrive in several
const WAVE_SECONDS := 15.0 # the next wave arrives after this, cleared or not

# Enemy threat, Act 1 values. Speeds in px/s (the player runs at 260).
const CHASER_SPEED := 135.0
const SHOOTER_SPEED := 85.0
const ELITE_SPEED := 125.0
const BOSS_SPEED := 105.0
const BOLT_SPEED := 320.0
const CONTACT_COOLDOWN := 0.75 # seconds between bites
const SHOOT_INTERVAL := 1.5
const BOSS_SHOOT_INTERVAL := 1.3

const TEMPO: Array[float] = [1.0, 1.15, 1.3] # by act; scales speeds, divides cooldowns
const TEMPO_PER_ENDLESS_ACT := 0.05
const TEMPO_MAX := 1.5 # keeps every enemy slower than the player
const LEAD: Array[float] = [0.0, 0.4, 0.7] # by act; how far shooters aim ahead of you (1 = perfect)


static func enemy_hp(base: int, act: int, boss := false) -> int:
	return roundi(base * pow(BOSS_HP if boss else ENEMY_HP, act - 1))


static func gold(base: int, act: int) -> int:
	return roundi(base * (1.0 + GOLD * (act - 1)))


## Enemies in an act's next fight room: act + 1, then 1.5x the previous fight (rounded up).
static func fight_enemies(act: int, fights_done: int) -> int:
	var count := act + 1
	for i in fights_done:
		count = ceili(count * GROWTH)
	return count


## Even groups of at most WAVE_LIMIT.
static func waves(count: int) -> Array[int]:
	var groups := ceili(count / float(WAVE_LIMIT))
	var out: Array[int] = []
	for i in groups:
		out.append(count / groups + (1 if i < count % groups else 0))
	return out


static func tempo(act: int) -> float:
	var extra := maxi(act - TEMPO.size(), 0) * TEMPO_PER_ENDLESS_ACT
	return minf(TEMPO[mini(act, TEMPO.size()) - 1] + extra, TEMPO_MAX)


static func lead(act: int) -> float:
	return LEAD[mini(act, LEAD.size()) - 1]
