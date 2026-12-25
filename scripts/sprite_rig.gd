@tool
extends RefCounted
## Procedural pose on top of a frame animation: squash, stretch, lean and bob, pinned at the feet.
## Only the sprite's transform changes; the body and its collider never do.

const STIFFNESS := 620.0
const DAMPING := 26.0
const MAX_STEP := 1.0 / 30.0 # keeps the spring stable through a slow frame

var foot := 24.0 # sprite origin to feet, world units
var bob := 0.0 # hop height while moving, for characters without a run strip
var breathe := 0.0 # idle chest rise, same
var lean_max := 0.12 # radians at full sideways speed
var crouch := 0.0 # 0..1 wind-up squish, set by the owner
var stretch_dir := Vector2.ZERO # dash direction, else zero
var shove := Vector2.ZERO # visual lunge, decays

var _sprite: Node2D
var _squash := Vector2.ONE
var _squash_vel := Vector2.ZERO
var _lean := 0.0
var _stretch := 0.0
var _last_dir := Vector2.RIGHT
var _time := randf() * TAU


func _init(sprite: Node2D, foot_offset: float) -> void:
	_sprite = sprite
	foot = foot_offset


## Snaps to a pose and springs back to rest, with a little overshoot.
func punch(squash: Vector2) -> void:
	_squash = squash
	_squash_vel = Vector2.ZERO


## motion: velocity as a share of full speed.
func update(delta: float, motion: Vector2) -> void:
	delta = minf(delta, MAX_STEP)
	_time += delta
	_squash_vel += ((Vector2.ONE - _squash) * STIFFNESS - _squash_vel * DAMPING) * delta
	_squash += _squash_vel * delta
	var ease_in := 1.0 - exp(-16.0 * delta)
	_lean = lerpf(_lean, clampf(motion.x, -1.0, 1.0) * lean_max, ease_in)
	shove = shove.lerp(Vector2.ZERO, ease_in)
	if stretch_dir != Vector2.ZERO:
		_last_dir = stretch_dir
	_stretch = lerpf(_stretch, 0.28 if stretch_dir != Vector2.ZERO else 0.0, 1.0 - exp(-30.0 * delta))

	var moving := motion.length_squared() > 0.01
	var size := _squash * Vector2(1.0 + 0.22 * crouch, 1.0 - 0.22 * crouch)
	var lift := 0.0
	if moving:
		var step := sin(_time * 17.0)
		size *= Vector2(1.0 - 0.035 * step, 1.0 + 0.035 * step)
		lift = absf(sin(_time * 8.5)) * bob
	elif breathe > 0.0:
		var breath := sin(_time * 3.2) * breathe
		size *= Vector2(1.0 - breath * 0.5, 1.0 + breath)

	var basis := Transform2D(_lean, size * Sprites.SCALE, 0.0, Vector2.ZERO)
	if _stretch > 0.002: # longer along the dash, thinner across it, whatever the angle
		var turn := Transform2D(_last_dir.angle(), Vector2.ZERO)
		basis = turn * Transform2D(0.0, Vector2(1.0 + _stretch, 1.0 - _stretch * 0.6), 0.0, Vector2.ZERO) * turn.affine_inverse() * basis
	basis.origin = Vector2(0, foot) - basis * Vector2(0, foot / Sprites.SCALE) + shove - Vector2(0, lift)
	_sprite.transform = basis
