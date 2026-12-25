@tool
extends RefCounted
## Per-act difficulty and reward scaling, all in one place. Act 1 is unscaled.

const FINAL_ACT := 3 # clearing it is a victory; play can continue endlessly
const ENEMY_HP := 1.45 # compounding, per act
const BOSS_HP := 1.6
const GOLD := 0.25 # extra share of the Act 1 amount, per act


static func enemy_hp(base: int, act: int, boss := false) -> int:
	return roundi(base * pow(BOSS_HP if boss else ENEMY_HP, act - 1))


static func gold(base: int, act: int) -> int:
	return roundi(base * (1.0 + GOLD * (act - 1)))
