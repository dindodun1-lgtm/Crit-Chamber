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
