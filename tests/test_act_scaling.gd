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
