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


func _ready() -> void:
	hp = max_hp
	add_to_group("player")
	_sprite = Sprites.make("knight_m")
	_sprite.offset.y = -4 # feet sit near the bottom of the body
	add_child(_sprite)
	_aim = Node2D.new()
	_weapon = Sprite2D.new()
	_weapon.scale = Vector2(Sprites.SCALE, Sprites.SCALE)
	_aim.add_child(_weapon)
	add_child(_aim)


## Shows the card's art on the aim pivot, grip held at the same spot for every length.
func set_weapon(card: WeaponCard) -> void:
	_weapon.texture = load(Sprites.DIR + "weapon_" + card.sprite_name + ".png")
	var bow := card.sprite_name == "bow"
	_weapon.rotation = 0.0 if bow else PI / 2.0 # art points up (the bow already faces +X)
	var length := _weapon.texture.get_height() * Sprites.SCALE
	_weapon.position.x = 34.0 if bow else maxf(34.0, length * 0.5 - 9.5)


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
