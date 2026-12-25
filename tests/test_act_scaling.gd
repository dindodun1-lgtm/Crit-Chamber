@tool
extends McpTestSuite

const ACT := preload("res://scripts/act_scaling.gd")


func suite_name() -> String:
	return "act_scaling"


func test_act_one_is_unscaled() -> void:
	assert_eq(ACT.enemy_hp(6, 1), 6)
	assert_eq(ACT.enemy_hp(24, 1, true), 24)
	assert_eq(ACT.gold(20, 1), 20)


func test_hp_compounds_per_act() -> void:
	assert_eq(ACT.enemy_hp(6, 2), 9) # 8.7
	assert_eq(ACT.enemy_hp(6, 3), 13) # 12.6
	assert_eq(ACT.enemy_hp(24, 2, true), 38) # 38.4
	assert_eq(ACT.enemy_hp(24, 3, true), 61) # 61.4


func test_gold_adds_a_quarter_per_act() -> void:
	assert_eq(ACT.gold(40, 2), 50)
	assert_eq(ACT.gold(40, 3), 60)


func test_fight_rooms_double_from_act_plus_one_up_to_twelve() -> void:
	for act in [1, 2, 3, 4]:
		assert_eq(ACT.fight_enemies(act, 0), act + 1, "first room of act %d" % act)
	assert_eq(ACT.fight_enemies(1, 1), 4)
	assert_eq(ACT.fight_enemies(1, 2), 8)
	assert_eq(ACT.fight_enemies(1, 3), 12) # 16, capped
	assert_eq(ACT.fight_enemies(4, 1), 10)
	assert_eq(ACT.fight_enemies(4, 2), 12)


func test_more_than_eight_come_in_two_waves() -> void:
	assert_eq(ACT.waves(8), [8] as Array[int])
	assert_eq(ACT.waves(10), [5, 5] as Array[int])
	assert_eq(ACT.waves(12), [6, 6] as Array[int])
