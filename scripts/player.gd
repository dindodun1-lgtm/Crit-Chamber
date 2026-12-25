extends CharacterBody2D

signal died
signal hurt

const SPEED := 260.0
const IFRAME_TIME := 0.8

@export var max_hp := 5
var hp := 5
var charms: Array[Charm] = []
var _iframes := 0.0
var _dead := false
const DASH_SPEED := 680.0
const DASH_DURATION := 0.16
const DASH_COOLDOWN := 0.65 # from the start of a dash; invincible 0.16 of it

var is_invincible := false
var _dash_time := 0.0
var _cooldown := 0.0
var _dash_dir := Vector2.ZERO
var _sprite: AnimatedSprite2D
var _aim: Node2D
var _weapon: Sprite2D

# --- animation only, nothing below feeds back into movement or combat ---
const RIG := preload("res://scripts/sprite_rig.gd")
const FOOT := 30.0
const GRIP := Vector2(12, 0) # the hand: weapons kick, swing and spin around it
const GHOST_GAP := 0.04 # four afterimages per dash
const HIT_POSE := 0.18
const PUFF_GAP := 0.12

var fx: Node2D # set by main
var reloading := false # active weapon is reloading; set by main
var _rig: RefCounted
var _grip: Node2D
var _grip_tween: Tween
var _card: WeaponCard
var _weapon_home := Vector2.ZERO
var _tip := 40.0 # aim pivot to the end of the weapon
var _dip := 0.0
var _ghost_time := 0.0
var _puff_time := 0.0
var _move_dir := Vector2.ZERO # last frame's walking direction
var _swing_side := 1.0
var scripted_motion := Vector2.ZERO # walk shown while a cutscene moves the body


func _ready() -> void:
	hp = max_hp
	add_to_group("player")
	_sprite = Sprites.make("knight_m")
	_sprite.offset.y = -4 # feet sit near the bottom of the body
	add_child(_sprite)
	_rig = RIG.new(_sprite, FOOT)
	_aim = Node2D.new()
	_grip = Node2D.new()
	_grip.position = GRIP
	_aim.add_child(_grip)
	_weapon = Sprite2D.new()
	_weapon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weapon.scale = Vector2(Sprites.SCALE, Sprites.SCALE)
	_grip.add_child(_weapon)
	add_child(_aim)


## Shows the card's art on the aim pivot, grip held at the same spot for every length.
func set_weapon(card: WeaponCard) -> void:
	_weapon.texture = load(Sprites.DIR + "weapon_" + card.sprite_name + ".png")
	var bow := card.sprite_name == "bow"
	_weapon.rotation = 0.0 if bow else PI / 2.0 # art points up (the bow already faces +X)
	var length := _weapon.texture.get_height() * Sprites.SCALE
	_weapon_home = Vector2(34.0 if bow else maxf(34.0, length * 0.5 - 9.5), 0) - GRIP
	_weapon.position = _weapon_home
	_tip = GRIP.x + _weapon_home.x + (_weapon.texture.get_width() * Sprites.SCALE if bow else length) * 0.5
	if _card != null and _card != card:
		_swap_pop()
	_card = card


## World position of the weapon's business end, kept close so flashes stay near the hand.
func muzzle(dir: Vector2) -> Vector2:
	return global_position + dir * minf(_tip, 66.0)


## Recoil or swing for one attack. `interval` is the time until the next one may start.
func play_attack(melee: bool, interval: float) -> void:
	var t := minf(1.0, interval * 0.9 / 0.24) # fast weapons compress the motion to fit
	var tw := _new_grip_tween()
	if melee:
		var s := swing_side()
		tw.tween_property(_grip, "rotation", -0.8 * s, 0.03 * t) # pull back
		tw.tween_property(_grip, "rotation", 1.15 * s, 0.06 * t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_grip, "position", GRIP + Vector2(8, 0), 0.05 * t)
		tw.tween_property(_grip, "rotation", 1.3 * s, 0.05 * t) # follow through
		tw.tween_property(_grip, "rotation", 0.0, 0.1 * t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_grip, "position", GRIP, 0.1 * t)
		_swing_side = -_swing_side
		_rig.punch(Vector2(1.08, 0.94))
	else:
		_grip.position = GRIP - Vector2(11, 0)
		_grip.rotation = -0.16 if absf(_aim.rotation) < PI / 2.0 else 0.16 # muzzle climbs
		tw.set_parallel()
		tw.tween_property(_grip, "position", GRIP, 0.17 * t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_grip, "rotation", 0.0, 0.14 * t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_rig.punch(Vector2(0.95, 1.05))


## +1 or -1: swings alternate direction.
func swing_side() -> float:
	return _swing_side


## Pained squash without taking a hit; used by cutscenes.
func flinch() -> void:
	_rig.punch(Vector2(1.25, 0.75))


## Cutscene poses: 0 stands, 1 is a full crouch.
func settle(amount: float) -> void:
	_rig.crouch = amount


func show_weapon(on: bool) -> void:
	_weapon.visible = on


func _swap_pop() -> void:
	var tw := _new_grip_tween()
	_grip.scale = Vector2(0.3, 0.3)
	_grip.rotation = -PI
	tw.set_parallel()
	tw.tween_property(_grip, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_grip, "rotation", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## One weapon motion at a time, always starting from the rest pose.
func _new_grip_tween() -> Tween:
	if _grip_tween != null:
		_grip_tween.kill()
	_grip.position = GRIP
	_grip.rotation = 0.0
	_grip.scale = Vector2.ONE
	_grip_tween = create_tween()
	return _grip_tween


func _process(delta: float) -> void:
	var active := is_physics_processing() and not _dead
	var dashing := active and _dash_time > 0.0
	var motion := (velocity / SPEED).limit_length(1.0) if active else scripted_motion
	if scripted_motion.x != 0.0:
		_sprite.flip_h = scripted_motion.x < 0.0
	if not active:
		_move_dir = Vector2.ZERO # no landing puff when control comes back somewhere else
	_rig.stretch_dir = _dash_dir.normalized() if dashing else Vector2.ZERO
	_rig.update(delta, motion)
	if _iframes > IFRAME_TIME - HIT_POSE:
		_sprite.play("hit")
	else:
		_sprite.play("run" if motion != Vector2.ZERO else "idle")
	_puff_time = maxf(_puff_time - delta, 0.0)

	# reload: the weapon sinks and throbs, then snaps back up
	_dip = move_toward(_dip, 1.0 if reloading else 0.0, delta * 9.0)
	var throb := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.014)
	_weapon.position = _weapon_home + Vector2(0, _dip * (9.0 + 3.0 * throb)).rotated(-_aim.rotation)
	_weapon.modulate = Color.WHITE.lerp(Color(0.5, 0.5, 0.62), _dip * (0.45 + 0.55 * throb))


## Soft landing when the walk stops or turns back on itself.
func _step_feel(input: Vector2) -> void:
	if _move_dir != Vector2.ZERO and (input == Vector2.ZERO or input.dot(_move_dir) < -0.2):
		_rig.punch(Vector2(1.14, 0.87))
		_puff(_move_dir)
	_move_dir = input


func _puff(dir: Vector2) -> void:
	if _puff_time <= 0.0 and fx != null:
		_puff_time = PUFF_GAP
		fx.dust(global_position + Vector2(0, FOOT), dir)


func _physics_process(delta: float) -> void:
	if _dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	_iframes = maxf(_iframes - delta, 0.0)
	modulate = Color(1, 1, 1, 0.35) if _iframes > 0.0 and int(_iframes * 16.0) % 2 == 0 else Color.WHITE
	var mouse := get_global_mouse_position()
	_aim.look_at(mouse)
	_sprite.flip_h = mouse.x < global_position.x
	_cooldown = maxf(_cooldown - delta, 0.0)
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if _dash_time <= 0.0 and _cooldown <= 0.0 and Input.is_action_just_pressed("dash"):
		_dash_dir = input if input != Vector2.ZERO else _aim.transform.x
		_dash_time = DASH_DURATION
		_cooldown = DASH_COOLDOWN
		is_invincible = true
		_ghost_time = 0.0
		_puff_time = 0.0
		_puff(-_dash_dir.normalized())

	if _dash_time > 0.0:
		if _ghost_time <= 0.0 and fx != null:
			_ghost_time += GHOST_GAP
			fx.ghost(_sprite)
		_ghost_time -= delta
		_dash_time -= delta
		velocity = _dash_dir * DASH_SPEED
		if _dash_time <= 0.0:
			is_invincible = false
			_rig.punch(Vector2(1.18, 0.84))
			_puff_time = 0.0
			_puff(_dash_dir.normalized())
			_move_dir = Vector2.ZERO
	else:
		velocity = input * SPEED
		_step_feel(input)

	move_and_slide()


func take_hit(amount: int) -> void:
	if _dead or is_invincible or _iframes > 0.0:
		return
	hp -= amount
	_iframes = IFRAME_TIME
	_rig.punch(Vector2(1.25, 0.75))
	hurt.emit()
	if hp <= 0:
		hp = 0
		_dead = true
		died.emit()
