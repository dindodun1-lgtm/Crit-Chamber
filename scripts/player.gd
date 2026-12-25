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
const DASH_COOLDOWN := 0.45

var is_invincible := false
var _dash_time := 0.0
var _cooldown := 0.0
var _dash_dir := Vector2.ZERO
var _sprite: AnimatedSprite2D
var _aim: Node2D


func _ready() -> void:
	hp = max_hp
	add_to_group("player")
	_sprite = Sprites.make("knight_m")
	_sprite.offset.y = -4 # feet sit near the bottom of the body
	add_child(_sprite)
	_aim = Node2D.new()
	var sword := Sprite2D.new()
	sword.texture = load(Sprites.DIR + "weapon_knight_sword.png")
	sword.scale = Vector2(Sprites.SCALE, Sprites.SCALE)
	sword.rotation = PI / 2.0 # art points up; pivot points along +X
	sword.position.x = 34.0
	_aim.add_child(sword)
	add_child(_aim)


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

	if _dash_time > 0.0:
		_dash_time -= delta
		velocity = _dash_dir * DASH_SPEED
		if _dash_time <= 0.0:
			is_invincible = false
	else:
		velocity = input * SPEED

	move_and_slide()
	_sprite.play("run" if velocity != Vector2.ZERO else "idle")


func take_hit(amount: int) -> void:
	if _dead or is_invincible or _iframes > 0.0:
		return
	hp -= amount
	_iframes = IFRAME_TIME
	hurt.emit()
	if hp <= 0:
		hp = 0
		_dead = true
		died.emit()
