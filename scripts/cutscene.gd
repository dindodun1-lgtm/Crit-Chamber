extends Node2D
## Short cutscenes for the shop, event and rest rooms. Lives inside the room's set, so leaving frees everything.
## Each scene is one tween: skipping just steps it to the end, and every state change
## (gold, HP, charm) is a callback in it, so a skipped scene pays out exactly the same.

const CARDS := preload("res://assets/fx/cards.png")
const TOKEN := preload("res://assets/fx/charm_token.png")
const SLEEP := preload("res://assets/fx/sleep_z.png")
const PROP := preload("res://scripts/room_prop.gd")
const UI := preload("res://scripts/ui.gd")
const PX := Sprites.SCALE
const BAR := 52.0
const SKIP_AFTER := 0.2 # so the key press that started a scene can't also skip it
const GOLD: Array[Color] = [Color("facb3e"), Color("ee8e2e"), Color("fdf7ed")]
const BLOOD: Array[Color] = [Color("da4e38"), Color("9f294e"), Color("ff6a4a")]
const DARK: Array[Color] = [Color("9f29c8"), Color("5f2d56"), Color("da4e38")]
const EMBERS: Array[Color] = [Color("ee8e2e"), Color("facb3e"), Color("da4e38")]
const STEAM: Array[Color] = [Color("fdf7ed"), Color("b6cbcf"), Color("d3bfa9")]
const WIND: Array[Color] = [Color("72d6ce"), Color("fdf7ed")]
const HOT_METAL := Color(1.6, 0.85, 0.5)
const BACK := 0
const WIN := 1
const LOSE := 2

var _main: Node
var _set: Node2D
var _tw: Tween
var _age := 0.0
var _bars := 0.0
var _top := ColorRect.new()
var _bottom := ColorRect.new()
var _hint: Label
var _cards: Array[Sprite2D] = []
var _hover: Node2D # art that floats until the room is left
var _hover_y := 0.0
var _stand := Vector2.ZERO # where the player is by this point of the scene being built
var _dwarf_x := 0.0


func setup(main: Node, room_set: Node2D) -> void:
	_main = main
	_set = room_set
	z_index = 8
	var layer := CanvasLayer.new()
	layer.layer = 0 # over the room, under the HUD
	add_child(layer)
	for bar: ColorRect in [_top, _bottom]:
		bar.color = UI.VOID
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(bar)
	_hint = Label.new()
	_hint.text = "[E] Skip"
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", UI.DIM)
	layer.add_child(_hint)
	_process(0.0)


func playing() -> bool:
	return _tw != null


func _process(delta: float) -> void:
	_age += delta
	_bars = move_toward(_bars, 1.0 if playing() else 0.0, delta * 5.0)
	var view := get_viewport_rect().size
	var h := roundf(BAR * _bars)
	_top.size = Vector2(view.x, h)
	_bottom.size = Vector2(view.x, h)
	_bottom.position.y = view.y - h
	_hint.position = Vector2(view.x - 90.0, view.y - h + 15.0)
	if _hover != null:
		_hover.position.y = _hover_y + roundf(sin(_age * 3.0) * 1.5) * PX


func _unhandled_input(event: InputEvent) -> void:
	if not playing() or _age < SKIP_AFTER or not event.is_pressed() or event.is_echo():
		return
	var key := event as InputEventKey
	if event.is_action("attack") or event.is_action("dash") or (key != null and key.physical_keycode == KEY_E):
		get_viewport().set_input_as_handled()
		skip()


func skip() -> void:
	if playing():
		_tw.custom_step(60.0)


# --- Scenes

## Mood beat before the choices appear. kind: 0 chest, 1 altar, 2 gambler.
func intro(kind: int) -> void:
	_begin(false)
	_tw.tween_interval(0.25) # the camera settles
	match kind:
		0:
			_rattle(0.25)
			_tw.tween_interval(0.18)
			_rattle(0.35)
			_tw.tween_interval(0.1)
		1:
			var skull: Node2D = _set.prop("skull")
			_tw.tween_callback(Sfx.play.bind("reload"))
			_surge(1.8, 0.35)
			_tw.parallel().tween_property(skull, "position:y", skull.position.y - 5.0 * PX, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tw.parallel().tween_callback(_burst.bind(skull.position - Vector2(0, 60), BLOOD, 14, 110.0, 60.0))
			_surge(1.0, 0.3)
			_tw.tween_callback(func() -> void:
				_hover = skull
				_hover_y = skull.position.y
				_age = 0.0)
		2:
			_deal(BACK)
			_shuffle(2)
	await _end()


## The lid flies up on a fountain of coins that rush to the player.
func chest_gold(pay: Callable) -> void:
	_begin()
	_rattle(0.4)
	_tw.tween_interval(0.15)
	_lid("full", [1, 2])
	_surge(2.0, 0.1)
	_tw.parallel().tween_callback(_burst.bind(_chest_mouth(), GOLD, 34, 170.0, 230.0))
	_coins(_chest_mouth(), 14, 0.0)
	_tw.tween_callback(_collect.bind(pay))
	_surge(1.0, 0.3)
	await _end()


## The same lid, but it has teeth.
func chest_ambush() -> void:
	_begin()
	_rattle(0.4)
	_tw.tween_interval(0.3) # a beat of nothing
	_lid("mimic", [1, 2])
	_surge(0.35, 0.05)
	_tw.parallel().tween_callback(_main.add_trauma.bind(0.6))
	_tw.parallel().tween_callback(Sfx.play.bind("enemy_death"))
	_tw.parallel().tween_callback(_burst.bind(_chest_mouth(), DARK, 40, 300.0, 120.0))
	_tw.tween_interval(0.18)
	for i in 2: # snap, snap
		_lid("mimic", [1, 0, 1, 2])
		_tw.tween_callback(_main.add_trauma.bind(0.3))
	_surge(1.0, 0.25)
	await _end()


## Three hearts leave the player for the pool; the altar answers with a charm.
func altar_offer(pay_heart: Callable, gain: Callable) -> void:
	_begin()
	var pool: Vector2 = _set.prop("altar").position + Vector2(0, -45)
	var from: Vector2 = _main.player.global_position
	for i in 3:
		var heart := _actor(load(Sprites.DIR + "ui_heart_full.png"), from)
		_tw.tween_callback(func() -> void:
			heart.visible = true
			pay_heart.call()
			_main.player.flinch()
			_main.add_trauma(0.25)
			Sfx.play("hit")
			_burst(from, BLOOD, 10, 130.0, 40.0))
		_tw.tween_method(_arc.bind(heart, from, pool, 70.0), 0.0, 1.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tw.tween_callback(func() -> void:
			heart.visible = false
			_set.surge += 0.35
			_burst(pool, BLOOD, 14, 120.0, 110.0))
	for i in 6: # blood climbs around the skull, tighter each time
		_tw.tween_callback(_ring.bind(pool - Vector2(0, 30 + i * 8), 66.0 - i * 9.0))
		_tw.tween_interval(0.06)
	var token := _actor(TOKEN, pool - Vector2(0, 70))
	_tw.tween_callback(func() -> void:
		token.visible = true
		_main.add_trauma(0.45)
		Sfx.play("reward_pick")
		_burst(token.position, GOLD, 30, 220.0, 0.0))
	_tw.tween_property(token, "scale", Vector2(PX, PX), 0.35).from(Vector2.ZERO).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_surge(1.0, 0.3)
	_tw.tween_method(_arc.bind(token, token.position, from, 40.0), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func() -> void:
		token.visible = false
		gain.call()
		_main.get_node("HUD").charm_gained()
		_burst(from, GOLD, 16, 150.0, 60.0))
	_tw.tween_interval(0.25)
	await _end()


## Bet, shuffle, and one card turned over.
func gamble(won: bool, pay: Callable) -> void:
	_begin()
	var dealer: Node2D = _set.prop("wizzard_m")
	var table := _table()
	var reveal := table - Vector2(0, 104) # above his hat, so his reaction shows
	var bets: Array[Sprite2D] = []
	var from: Vector2 = _main.player.global_position
	for i in 2:
		var bet := _actor(load(Sprites.DIR + "coin_anim_f0.png"), from)
		bets.append(bet)
		var spot := table + Vector2(-9 + i * 18, 30)
		_tw.tween_callback(bet.set_visible.bind(true))
		_tw.tween_method(_arc.bind(bet, from, spot, 50.0), 0.0, 1.0, 0.18)
		_tw.tween_callback(Sfx.play.bind("reload"))
	_deal(BACK)
	_shuffle(4)
	var card := _cards[1]
	_tw.tween_property(card, "position", reveal, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_interval(0.3) # hold your breath
	_tw.tween_property(card, "scale:x", 0.0, 0.08)
	_tw.tween_callback(card.set_frame.bind(WIN if won else LOSE))
	_tw.tween_property(card, "scale:x", PX, 0.08)
	if won:
		_tw.tween_callback(Sfx.play.bind("reward_pick"))
		_tw.tween_callback(_burst.bind(reveal, GOLD, 26, 190.0, 60.0))
		_surge(1.7, 0.1)
		_tw.parallel().tween_property(dealer, "scale", Vector2(1.12, 0.84), 0.12) # deflates
		for bet in bets:
			_tw.tween_callback(bet.hide)
		_coins(table, 10, 0.1)
		_tw.tween_callback(_collect.bind(pay))
		_surge(1.0, 0.2)
		_tw.parallel().tween_property(dealer, "scale", Vector2.ONE, 0.2)
	else:
		_tw.tween_callback(Sfx.play.bind("enemy_death"))
		_tw.tween_callback(_burst.bind(reveal, DARK, 22, 170.0, 0.0))
		_surge(0.5, 0.1)
		for i in 2: # a little victory dance
			_tw.tween_property(dealer, "position:y", dealer.position.y - 12.0, 0.09).set_ease(Tween.EASE_OUT)
			_tw.tween_property(dealer, "position:y", dealer.position.y, 0.09).set_ease(Tween.EASE_IN)
		_surge(1.0, 0.2)
	_tw.tween_interval(0.35)
	await _end()


# --- Shop

## The dwarf hops to attention and his wares jump along the counter.
func shop_intro() -> void:
	_begin(false)
	_tw.tween_interval(0.2)
	_hop(_set.prop("dwarf_m"), 15.0, 0.12)
	_tw.tween_callback(Sfx.play.bind("reload"))
	var wares: Array[Node2D] = []
	for p: Node2D in _set.props:
		if p.art.begins_with("flask") and p.position.y > -160.0 and absf(p.position.x) < 100.0:
			wares.append(p)
	for w in wares:
		_hop(w, 12.0, 0.07)
		_tw.parallel().tween_callback(_burst.bind(w.position - Vector2(0, 45), GOLD, 4, 70.0, 20.0))
	_tw.tween_interval(0.1)
	await _end()


## Coins over the counter, goods held up, then thrown to the player.
func shop_sell(goods: Texture2D, pay: Callable, give: Callable) -> void:
	_begin()
	_pay_dealer(pay)
	var item := _actor(goods, _counter())
	_tw.tween_callback(item.show)
	_tw.tween_property(item, "position", _counter() - Vector2(0, 100), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(_burst.bind(_counter() - Vector2(0, 100), GOLD, 18, 170.0, 0.0))
	_hop(_set.prop("dwarf_m"), 12.0, 0.08)
	_tw.tween_interval(0.12)
	_hand_over(item, _counter() - Vector2(0, 100), give)
	await _end()


## A speed tune-up: the dwarf walks to his anvil, hammers the weapon and quenches it.
func shop_tune(weapon: Texture2D, pay: Callable, give: Callable) -> void:
	_begin()
	_pay_dealer(pay)
	_dwarf_to("anvil")
	var item := _hand_in(weapon, _surface("anvil"), PI / 2.0)
	_tw.parallel().tween_property(item, "modulate", HOT_METAL, 0.3)
	_forge(item)
	_hand_over(item, _surface("bucket"), give)
	_dwarf_home()
	await _end()


## A damage level on a weapon you brought: the dwarf puts it to the grindstone.
func shop_sharpen(weapon: Texture2D, pay: Callable, give: Callable) -> void:
	_begin()
	_pay_dealer(pay)
	_dwarf_to("grindstone")
	var item := _hand_in(weapon, _surface("grindstone") - Vector2(0, 40))
	_grind(item)
	_hand_over(item, _rest_spot("grindstone"), give)
	_dwarf_home()
	await _end()


## He keeps behind the counter, so only x changes.
func _dwarf_to(tool: String) -> void:
	_dwarf_walk(0.0, _set.prop(tool).position.x)


func _dwarf_home() -> void:
	_dwarf_walk(_dwarf_x, 0.0)


func _dwarf_walk(from: float, to: float) -> void:
	var dwarf: Node2D = _set.prop("dwarf_m")
	var art: AnimatedSprite2D = dwarf.get_child(0)
	_dwarf_x = to
	_tw.tween_callback(func() -> void:
		art.flip_h = to < from
		art.play("run"))
	_tw.tween_property(dwarf, "position:x", to, absf(to - from) / 330.0)
	_tw.tween_callback(func() -> void:
		art.flip_h = false
		art.play("idle"))


func _counter() -> Vector2:
	return _set.station_pos() - Vector2(0, 56)


func _pay_dealer(pay: Callable) -> void:
	var from: Vector2 = _main.player.global_position
	_tw.tween_interval(0.12)
	for i in 3:
		var coin := _actor(load(Sprites.DIR + "coin_anim_f0.png"), from)
		var spot := _counter() + Vector2((i - 1) * 20, 6)
		_tw.tween_callback(coin.show)
		_tw.tween_method(_arc.bind(coin, from, spot, 45.0), 0.0, 1.0, 0.11)
		_tw.tween_callback(coin.hide)
		_tw.tween_callback(_burst.bind(spot, GOLD, 4, 80.0, 40.0))
	_tw.tween_callback(pay)
	_tw.tween_callback(Sfx.play.bind("reload"))


# --- Campsite

## The fire leaps up to greet you and you crouch beside it.
func camp_intro() -> void:
	_begin(false)
	_tw.tween_interval(0.2)
	_tw.tween_callback(_main.player.settle.bind(0.55))
	_tw.tween_callback(_burst.bind(_fire(), EMBERS, 22, 70.0, 210.0))
	_surge(1.45, 0.2)
	_surge(1.0, 0.35)
	_tw.tween_callback(_main.player.settle.bind(0.0))
	await _end()


## Night falls, you doze by the fire, and morning brings the hearts back one by one.
func camp_sleep(hearts: int, heal: Callable) -> void:
	_begin()
	var bed: Vector2 = _main.player.global_position
	_tw.tween_callback(_main.player.settle.bind(1.0))
	_tw.tween_callback(_main.player.show_weapon.bind(false))
	_surge(0.2, 0.5)
	for i in 3:
		var z := _actor(SLEEP, bed + Vector2(16, -34))
		_tw.tween_callback(z.show)
		_tw.tween_property(z, "position", bed + Vector2(40 + i * 5, -96), 0.42).set_ease(Tween.EASE_OUT)
		_tw.parallel().tween_property(z, "scale", Vector2(PX, PX), 0.2).from(Vector2.ZERO)
		_tw.tween_callback(z.hide)
	_surge(1.35, 0.5) # dawn
	_tw.parallel().tween_callback(_burst.bind(_fire(), EMBERS, 18, 70.0, 190.0))
	for i in hearts:
		var heart := _actor(load(Sprites.DIR + "ui_heart_full.png"), _fire())
		_tw.tween_callback(heart.show)
		_tw.tween_method(_arc.bind(heart, _fire(), bed, 80.0), 0.0, 1.0, 0.24)
		_tw.tween_callback(heart.hide)
		_tw.tween_callback(heal)
		_tw.tween_callback(Sfx.play.bind("reload"))
		_tw.tween_callback(_burst.bind(bed, BLOOD, 10, 120.0, 60.0))
	_tw.tween_callback(func() -> void:
		_main.player.settle(0.0)
		_main.player.show_weapon(true)
		_main.player.flinch() # a stretch on waking
		Sfx.play("reward_pick"))
	_surge(1.0, 0.25)
	_tw.tween_interval(0.2)
	await _end()


## You walk to the grindstone (damage), or heat the weapon in the fire and work it on
## the anvil (speed).
func camp_forge(weapon: Texture2D, speed: bool, give: Callable) -> void:
	_begin()
	_tw.tween_interval(0.12)
	if speed:
		_walk_to("anvil")
		var item := _hand_in(weapon, _fire() - Vector2(0, 40), PI / 2.0)
		_tw.tween_callback(_burst.bind(_fire(), EMBERS, 20, 70.0, 200.0))
		_surge(1.35, 0.2)
		_tw.parallel().tween_property(item, "modulate", HOT_METAL, 0.3)
		_tw.tween_method(_arc.bind(item, _fire() - Vector2(0, 40), _surface("anvil"), 40.0), 0.0, 1.0, 0.24)
		_forge(item)
		_surge(1.0, 0.1)
		_hand_over(item, _surface("bucket"), give)
	else:
		_walk_to("grindstone")
		var item := _hand_in(weapon, _surface("grindstone") - Vector2(0, 40))
		_grind(item)
		_hand_over(item, _rest_spot("grindstone"), give)
	await _end()


## Follows the room's walkable grid round the fire to the front of a tool.
func _walk_to(tool: String) -> void:
	var nav: RefCounted = _main.nav
	var points := PackedVector2Array([_stand])
	points.append_array(nav.grid.get_point_path(nav.open_cell(_stand), nav.open_cell(_set.prop(tool).position + Vector2(0, 46))))
	var length := 0.0
	for i in range(1, points.size()):
		length += points[i - 1].distance_to(points[i])
	_stand = points[-1]
	if length > 1.0:
		_tw.tween_method(_walk.bind(points, length), 0.0, 1.0, length / 260.0)
	_tw.tween_callback(func() -> void: _main.player.scripted_motion = Vector2.ZERO)


func _walk(t: float, points: PackedVector2Array, length: float) -> void:
	var left := t * length
	for i in range(1, points.size()):
		var step := points[i - 1].distance_to(points[i])
		if left <= step or i == points.size() - 1:
			_main.player.scripted_motion = points[i - 1].direction_to(points[i])
			_main.player.global_position = points[i - 1].lerp(points[i], clampf(left / maxf(step, 0.01), 0.0, 1.0))
			break
		left -= step
	_main.frame_station(true)


func _fire() -> Vector2:
	return _set.prop("campfire").position - Vector2(0, 6)


# --- Weapon work, shared by the dwarf and the campsite

## Working surface of a tool, in the room.
func _surface(tool: String) -> Vector2:
	var art: Sprite2D = _set.prop(tool).get_child(0)
	return _set.prop(tool).position + art.position - Vector2(0, art.texture.get_height() * PX * 0.5 - 4.0)


## Where the last step on a tool leaves the weapon.
func _rest_spot(tool: String) -> Vector2:
	return _surface(tool) - Vector2(0, 46)


## The player's weapon leaves the hand and lands at `spot`, turned to `angle`.
func _hand_in(weapon: Texture2D, spot: Vector2, angle := 0.0) -> Sprite2D:
	var item := _actor(weapon, _stand)
	_tw.tween_callback(func() -> void:
		item.show()
		_main.player.show_weapon(false))
	_tw.tween_method(_arc.bind(item, _stand, spot, 50.0), 0.0, 1.0, 0.26)
	_tw.parallel().tween_property(item, "rotation", angle, 0.26)
	return item


## Hammered on the anvil while hot, then plunged into the bucket.
func _forge(item: Sprite2D) -> void:
	_hammer(item, _surface("anvil"), 3)
	var water := _surface("bucket")
	var above := water - Vector2(0, item.texture.get_height() * PX * 0.5 + 6.0)
	_tw.tween_method(_arc.bind(item, _surface("anvil"), above, 24.0), 0.0, 1.0, 0.18)
	_tw.parallel().tween_property(item, "rotation", PI, 0.18)
	_tw.tween_property(item, "position", above + Vector2(0, 18), 0.07)
	_tw.tween_callback(Sfx.play.bind("reload"))
	for i in 5: # steam rises for as long as it is under
		_tw.tween_callback(_main.fx.burst.bind(water, STEAM, 9, 70.0, 110.0, -120.0))
		_tw.tween_interval(0.05)
	_tw.parallel().tween_property(item, "modulate", Color.WHITE, 0.05)
	_tw.tween_property(item, "position", water, 0.12)
	_tw.parallel().tween_property(item, "rotation", TAU, 0.12)


## Three strokes across the turning wheel, sparks streaming off it.
func _grind(item: Sprite2D) -> void:
	var wheel: Sprite2D = _set.prop("grindstone").get_child(0)
	var edge := _surface("grindstone") + Vector2(6, 0)
	var held := edge + Vector2(item.texture.get_height() * PX * 0.5 - 12.0, -5) # the tip on the stone
	_tw.tween_property(item, "position", held, 0.12)
	_tw.parallel().tween_property(item, "rotation", -PI / 2.0 - 0.12, 0.12)
	_tw.tween_method(func(t: float) -> void:
		wheel.frame = int(t * 40.0) % 4
		item.position = held + Vector2(sin(t * TAU * 3.0) * 9.0, 0), 0.0, 1.0, 1.15)
	for i in 28:
		_tw.parallel().tween_callback(_sparks.bind(edge)).set_delay(i * 0.04)
	for i in 3:
		_tw.parallel().tween_callback(Sfx.play.bind("hit")).set_delay(i * 0.38)
		_tw.parallel().tween_callback(_main.add_trauma.bind(0.2)).set_delay(i * 0.38)
	_tw.tween_property(item, "position", _rest_spot("grindstone"), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_property(item, "rotation", 0.0, 0.14)
	_tw.tween_callback(_burst.bind(_rest_spot("grindstone") - Vector2(0, 20), WIND, 14, 160.0, 0.0)) # a clean edge catches the light
	_tw.tween_interval(0.15)


## The wheel turns toward the left, so that is where they fly.
func _sparks(from: Vector2) -> void:
	for i in 4:
		_main.fx.glow.add_bit(from, Vector2(randf_range(-420, -160), randf_range(-190, 10)), EMBERS[i % 3], randf_range(0.18, 0.4), 1, 620.0)


func _hammer(item: Sprite2D, spot: Vector2, hits: int) -> void:
	var tool := _actor(load(Sprites.DIR + "weapon_hammer.png"), spot + Vector2(36, -16))
	tool.offset = Vector2(0, -8) # swings from the grip
	tool.rotation = 0.5
	_tw.tween_callback(tool.show)
	for i in hits:
		_tw.tween_property(tool, "rotation", 0.8, 0.1).set_ease(Tween.EASE_OUT)
		_tw.tween_property(tool, "rotation", -1.2, 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		_tw.tween_callback(func() -> void:
			Sfx.play("hit")
			_main.add_trauma(0.22 + i * 0.06)
			_burst(spot, EMBERS, 14 + i * 6, 220.0, 90.0))
		_tw.tween_property(item, "scale", Vector2(PX, PX), 0.09).from(Vector2(PX * 1.3, PX * 0.75))
	_tw.tween_callback(tool.hide)


## Goods fly to the player, and only then count as theirs.
func _hand_over(item: Sprite2D, from: Vector2, give: Callable) -> void:
	_tw.tween_method(_arc.bind(item, from, _stand, 50.0), 0.0, 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func() -> void:
		item.hide()
		_main.player.show_weapon(true)
		give.call())
	_tw.tween_callback(_collect.bind(func() -> void: pass))
	_tw.tween_interval(0.25)


# --- Staging

## Hops the art, not the prop: moving the prop would change its draw order.
func _hop(prop: Node2D, height: float, seconds: float) -> void:
	var art: Node2D = prop.get_child(0)
	var y := art.position.y
	_tw.tween_property(art, "position:y", y - height, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw.tween_property(art, "position:y", y, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Intros lead straight into the choice box, so they use its framing and the camera moves once.
func _begin(centered := true) -> void:
	for c in get_children():
		if c is Sprite2D:
			c.queue_free()
	_cards.clear()
	_age = 0.0
	_stand = _main.player.global_position
	_main.frame_station(centered)
	_tw = create_tween()


func _end() -> void:
	await _tw.finished
	_tw = null
	_main.frame_station(false)


## Hidden sprite that the scene moves around; freed with the next scene or the room.
func _actor(tex: Texture2D, pos: Vector2, frames := 1) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.material = PROP.unshaded()
	s.scale = Vector2(PX, PX)
	s.position = pos
	s.visible = false
	add_child(s)
	return s


func _arc(t: float, node: Node2D, from: Vector2, to: Vector2, height: float) -> void:
	node.position = from.lerp(to, t) - Vector2(0, height * 4.0 * t * (1.0 - t))


func _burst(pos: Vector2, colors: Array[Color], count: int, speed: float, upward: float) -> void:
	_main.fx.burst(pos, colors, count, speed, upward)


func _surge(to: float, seconds: float) -> void:
	_tw.tween_property(_set, "surge", to, seconds)


# Chest

func _chest() -> Node2D:
	return _set.prop("chest_full_open_anim_f0")


func _chest_mouth() -> Vector2:
	return _chest().position - Vector2(0, 6)


func _rattle(seconds: float) -> void:
	var chest := _chest()
	var home := chest.position
	_tw.tween_callback(Sfx.play.bind("reload"))
	_tw.tween_callback(func() -> void: _main.fx.dust(home + Vector2(0, 24)))
	_tw.tween_method(func(t: float) -> void:
		var shake := 0.0 if t >= 1.0 else (PX if int(t * seconds * 30.0) % 2 == 0 else -PX)
		chest.position.x = home.x + shake
		chest.rotation = shake * 0.02, 0.0, 1.0, seconds)


## Steps the lid through frames of "full" (gold) or "mimic" (teeth).
func _lid(kind: String, frames: Array) -> void:
	var art: Sprite2D = _chest().get_child(0)
	for f: int in frames:
		_tw.tween_callback(art.set_texture.bind(load(Sprites.DIR + "chest_%s_open_anim_f%d.png" % [kind, f])))
		_tw.tween_interval(0.07)


## Coins pop out of `from`, then stream to the player.
func _coins(from: Vector2, count: int, delay: float) -> void:
	var coins: Array[Sprite2D] = []
	for i in count:
		coins.append(_actor(load(Sprites.DIR + "coin_anim_f%d.png" % (i % 4)), from))
	_tw.tween_interval(delay + 0.001)
	var lands: Array[Vector2] = []
	for i in count:
		var land := from + Vector2.from_angle(PI * (i + 0.5) / count) * Vector2(randf_range(60, 120), randf_range(40, 70)) + Vector2(0, 20)
		lands.append(land)
		_tw.parallel().tween_callback(coins[i].set_visible.bind(true)).set_delay(i * 0.02)
		_tw.parallel().tween_method(_arc.bind(coins[i], from, land, randf_range(60, 100)), 0.0, 1.0, 0.42).set_delay(i * 0.02)
	_tw.tween_interval(0.12)
	var home: Vector2 = _main.player.global_position
	for i in count:
		_tw.parallel().tween_property(coins[i], "position", home, 0.22).set_delay(0.12 + i * 0.02).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tw.parallel().tween_callback(coins[i].hide).set_delay(0.34 + i * 0.02)


func _collect(pay: Callable) -> void:
	pay.call()
	Sfx.play("reward_pick")
	_burst(_main.player.global_position, GOLD, 14, 130.0, 50.0)


# Altar

func _ring(center: Vector2, radius: float) -> void:
	for i in 10:
		var a := TAU * i / 10.0 + radius
		_main.fx.glow.add_bit(center + Vector2.from_angle(a) * Vector2(radius, radius * 0.4), Vector2.from_angle(a + PI / 2.0) * 70.0 - Vector2(0, 60), BLOOD[i % 3], 0.35, 2)


# Gambler

func _table() -> Vector2:
	return _set.station_pos() - Vector2(0, 54)


func _card_spot(i: int) -> Vector2:
	return _table() + Vector2((i - 1) * 42.0, 0)


func _deal(face: int) -> void:
	var hands: Vector2 = _set.prop("wizzard_m").position
	for i in 3:
		var c := _actor(CARDS, hands, 3)
		c.frame = face
		_cards.append(c)
		_tw.tween_callback(c.set_visible.bind(true))
		_tw.tween_method(_arc.bind(c, hands, _card_spot(i), 24.0), 0.0, 1.0, 0.11)


## Swaps pairs of cards, one passing over the other. The middle seat is always _cards[1].
func _shuffle(times: int) -> void:
	for n in times:
		var a := n % 2
		var b := a + 1
		var first := _cards[a]
		_tw.tween_method(_arc.bind(first, _card_spot(a), _card_spot(b), 26.0), 0.0, 1.0, 0.13)
		_tw.parallel().tween_method(_arc.bind(_cards[b], _card_spot(b), _card_spot(a), -14.0), 0.0, 1.0, 0.13)
		_cards[a] = _cards[b]
		_cards[b] = first
