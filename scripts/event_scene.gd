extends Node2D
## Short cutscenes for the event rooms. Lives inside the room's set, so leaving frees everything.
## Each scene is one tween: skipping just steps it to the end, and every state change
## (gold, HP, charm) is a callback in it, so a skipped scene pays out exactly the same.

const CARDS := preload("res://assets/fx/cards.png")
const TOKEN := preload("res://assets/fx/charm_token.png")
const PROP := preload("res://scripts/room_prop.gd")
const UI := preload("res://scripts/ui.gd")
const PX := Sprites.SCALE
const BAR := 52.0
const SKIP_AFTER := 0.2 # so the key press that started a scene can't also skip it
const GOLD: Array[Color] = [Color("facb3e"), Color("ee8e2e"), Color("fdf7ed")]
const BLOOD: Array[Color] = [Color("da4e38"), Color("9f294e"), Color("ff6a4a")]
const DARK: Array[Color] = [Color("9f29c8"), Color("5f2d56"), Color("da4e38")]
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
	_begin()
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


# --- Staging

func _begin() -> void:
	for c in get_children():
		if c is Sprite2D:
			c.queue_free()
	_cards.clear()
	_age = 0.0
	_main.frame_station(true)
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
