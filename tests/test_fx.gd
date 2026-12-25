@tool
extends McpTestSuite
## Animation layer: effects always expire, stay capped, and leave balance alone.

const FX := preload("res://scripts/fx.gd")
const LAYER := preload("res://scripts/fx_layer.gd")
const WINDUP := preload("res://scripts/windup.gd")
const RIG := preload("res://scripts/sprite_rig.gd")
const CALC := preload("res://scripts/damage_calc.gd")
const DELTA := 1.0 / 60.0


func suite_name() -> String:
	return "fx"


## Frames at which a target always in range gets attacked.
func _attack_frames(interval: float, seconds: float, windup: RefCounted) -> Array[int]:
	var out: Array[int] = []
	var timer := 0.0
	for f in int(seconds / DELTA):
		timer = maxf(timer - DELTA, 0.0)
		if windup != null:
			windup.tick(DELTA, true, timer)
		if timer <= 0.0 and (windup == null or windup.ready()):
			timer = interval
			out.append(f)
			if windup != null:
				windup.reset()
	return out


func test_windup_keeps_the_attack_rate() -> void:
	# every cooldown in the game, from Act 1 to the tempo cap
	for interval: float in [0.75, 1.3, 1.5]:
		for tempo: float in [1.0, 1.15, 1.3, 1.5]:
			for wind: float in [0.18, 0.22, 0.25]:
				var plain := _attack_frames(interval / tempo, 20.0, null)
				var told := _attack_frames(interval / tempo, 20.0, WINDUP.new(wind))
				assert_eq(told[1] - told[0], plain[1] - plain[0], "gap at %.2f / %.2f" % [interval, tempo])
				assert_eq(told[-1] - told[0], (plain[1] - plain[0]) * (told.size() - 1), "drifts at %.2f / %.2f" % [interval, tempo])


func test_first_attack_waits_for_the_tell_and_escaping_resets_it() -> void:
	var w := WINDUP.new(0.2)
	assert_true(absi(_attack_frames(1.0, 1.0, w)[0] - 12) <= 1, "about 0.2 s")
	w.reset()
	for i in 6:
		w.tick(DELTA, true, 0.0)
	w.tick(DELTA, false, 0.0)
	assert_true(w.progress() > 0.0, "a flicker of cover does not reset it")
	for i in 10:
		w.tick(DELTA, false, 0.0)
	assert_eq(w.progress(), 0.0)


func test_effects_expire_and_stay_capped() -> void:
	var l: Node2D = track(LAYER.new())
	for i in 2000:
		l.add_bit(Vector2.ZERO, Vector2(50, 0), Color.WHITE, 0.3)
		l.add_sprite(FX.DUST, Transform2D.IDENTITY, Color.WHITE, 0.3, {"frames": 5, "delay": 0.05})
	assert_eq(l.bits.size(), LAYER.MAX_BITS)
	assert_eq(l.sprites.size(), LAYER.MAX_SPRITES)
	for i in 25:
		l.advance(DELTA)
	assert_eq(l.bits.size() + l.sprites.size(), 0, "nothing outlives its life")


func test_clear_empties_every_layer_and_scuffs_are_capped() -> void:
	var fx: Node2D = track(FX.new())
	for i in 60:
		fx.scuff(Vector2.ZERO, Color.RED)
		fx.impact(Vector2.ZERO, Vector2.RIGHT, Color.RED, true)
		fx.dust(Vector2.ZERO)
		fx.burst(Vector2.ZERO, [Color.RED] as Array[Color], 2, 50.0)
		fx.trail(Vector2.ZERO, Vector2(20, 0), Color.RED)
	assert_eq(fx.floor_marks.sprites.size(), FX.MAX_SCUFFS)
	fx.clear()
	for l: Node2D in [fx.floor_marks, fx.under, fx.under_flat, fx.over, fx.over_flat, fx.glow]:
		assert_eq(l.sprites.size() + l.bits.size(), 0)


func test_rig_settles_at_the_normal_scale_with_feet_planted() -> void:
	var s: Node2D = track(Node2D.new())
	var rig := RIG.new(s, 24.0)
	rig.punch(Vector2(1.3, 0.7))
	rig.update(DELTA, Vector2.ZERO)
	assert_true((s.transform * Vector2(0, 8)).distance_to(Vector2(0, 24)) < 0.01, "feet stay put while squashed")
	for i in 120:
		rig.update(DELTA, Vector2.ZERO)
	assert_true(s.scale.distance_to(Vector2(3, 3)) < 0.01)
	assert_true(s.position.length() < 0.05)


func test_damage_reports_which_charms_fired() -> void:
	var flat := Charm.new()
	flat.effect_type = Charm.EffectType.FLAT_DMG
	flat.value = 2.0
	var swap := Charm.new()
	swap.effect_type = Charm.EffectType.SWAP_MULT
	swap.value = 2.0
	var r := CALC.calculate(6, 0, [swap, flat, swap], {"swapped_type": false})
	assert_eq(r.final_damage, 8)
	assert_eq(r.charms_fired, [1] as Array[int])
	r = CALC.calculate(6, 0, [swap, flat, swap], {"swapped_type": true, "vulnerabilities": [0]})
	assert_eq(r.final_damage, 56) # ((6 * 2) + 2) * 2, then x2
	assert_eq(r.charms_fired, [0, 1, 2] as Array[int])
	assert_true(is_equal_approx(r.charm_ratio, 28.0 / 6.0), "vulnerability is not a charm")


func test_art_is_hard_edged() -> void:
	for tex: Texture2D in [FX.SLASH, FX.MUZZLE, FX.SPARK, FX.DUST, FX.SCUFF]:
		var img := tex.get_image()
		var soft := 0
		for x in img.get_width():
			for y in img.get_height():
				var a := img.get_pixel(x, y).a
				if a > 0.0 and a < 1.0:
					soft += 1
		assert_eq(soft, 0, tex.resource_path)
