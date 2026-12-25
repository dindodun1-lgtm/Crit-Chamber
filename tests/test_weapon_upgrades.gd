@tool
extends McpTestSuite
## Upgrade levels on a weapon card.


func suite_name() -> String:
	return "weapon_upgrades"


func _card(rate: float) -> WeaponCard:
	var c := WeaponCard.new()
	c.card_name = "Test"
	c.base_damage = 6
	c.max_charges = 6
	c.fire_rate = rate
	return c


func test_damage_adds_one_and_stops_at_three() -> void:
	var c := _card(1.0)
	for i in 3:
		assert_true(c.can_damage())
		c.upgrade_damage()
	assert_eq(c.base_damage, 9)
	assert_true(not c.can_damage())


func test_speed_compounds_and_adds_a_charge_and_quickens_reload() -> void:
	var c := _card(1.0)
	c.upgrade_speed()
	c.upgrade_speed()
	assert_true(is_equal_approx(c.fire_rate, 1.19 * 1.19))
	assert_eq(c.max_charges, 8)
	assert_true(is_equal_approx(c.reload_time(), 0.7 * 0.92 * 0.92))


func test_speed_has_floors() -> void:
	var c := _card(1.8)
	while c.can_speed():
		c.upgrade_speed()
	assert_eq(c.spd_level, 10)
	assert_eq(c.shot_interval(), 0.1)
	assert_true(c.reload_time() >= 0.3 and c.reload_time() < 0.31)


func test_level_text_names_both_tracks() -> void:
	var c := _card(1.0)
	assert_eq(c.level_text(), "")
	assert_eq(c.title(), "Test")
	c.upgrade_damage()
	c.upgrade_speed()
	c.upgrade_speed()
	assert_eq(c.level_text(), "DMG +1 / SPD +2")
	assert_eq(c.card_name, "Test")
