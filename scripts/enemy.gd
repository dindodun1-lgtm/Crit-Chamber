extends CharacterBody2D

signal died

enum EnemyType { CHASER, SHOOTER }

@export var enemy_type: EnemyType = EnemyType.CHASER
@export var max_hp: int = 6
@export var move_speed: float = 90.0
@export var resistances: Array[int] = [] # WeaponCard.DamageType values
@export var vulnerabilities: Array[int] = []
@export var is_boss := false
@export var is_elite := false

const CONTACT_RANGE := 40.0 # two 28px bodies touch 28 apart face on, 39.6 corner to corner
const TUNING := preload("res://scripts/act_scaling.gd")
const SHOOT_MIN := 200.0
const SHOOT_MAX := 320.0
const BOSS_BODY := Vector2(60, 72)
const ELITE_BODY := Vector2(36, 36) # no wider than room_nav.gd's path margin
const ELITE_CONTACT := 46.0 # as CONTACT_RANGE, for a 36px body
const FLASH_SHADER := "shader_type canvas_item;
uniform float flash = 0.0;
uniform float warn = 0.0;
uniform vec3 warn_color = vec3(1.0);
void fragment() { COLOR.rgb = mix(mix(COLOR.rgb, warn_color, warn), vec3(1.0), flash); }"
const RIG := preload("res://scripts/sprite_rig.gd")
const WINDUP := preload("res://scripts/windup.gd")
const BITE_WINDUP := 0.18
const SHOT_WINDUP := 0.22
const BOSS_WINDUP := 0.25
const BITE_WARN := Color(1.0, 0.3, 0.15)
const SHOT_WARN := Color(0.95, 0.6, 1.0) # a brighter take on the bolt colour
const BLOOD := {"goblin": Color("3d734f"), "necromancer": Color("9f294e"), "ogre": Color("8f4029"), "big_demon": Color("da4e38")}

static var _flash_shader: Shader

var tempo := 1.0 # act aggression; set by main before the enemy enters the tree
var lead := 0.0
var hp: int
var dead := false
var _player: Node2D
var _timer := 0.0
var _knock := Vector2.ZERO
var hit_radius := 22.0

var _rig: RefCounted
var _windup: RefCounted
var _blood := Color.WHITE
var _foot := 24.0

var visual: AnimatedSprite2D
@onready var hp_bar: ProgressBar = $HPBar


func _ready() -> void:
	hp = max_hp
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	var prefix := "goblin" if enemy_type == EnemyType.CHASER else "necromancer"
	if is_boss:
		prefix = "big_demon"
		hit_radius = 42.0
		_set_body(BOSS_BODY)
	elif is_elite:
		prefix = "ogre"
		hit_radius = 34.0
		_set_body(ELITE_BODY)
	visual = Sprites.make(prefix)
	if _flash_shader == null:
		_flash_shader = Shader.new()
		_flash_shader.code = FLASH_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _flash_shader
	mat.set_shader_parameter("warn_color", BITE_WARN if enemy_type == EnemyType.CHASER else SHOT_WARN)
	visual.material = mat
	add_child(visual)
	visual.frame = randi() % 4 # packs don't march in step
	visual.speed_scale = tempo
	var half_h := visual.sprite_frames.get_frame_texture("idle", 0).get_height() * Sprites.SCALE * 0.5
	_foot = half_h
	_blood = BLOOD[prefix]
	_rig = RIG.new(visual, half_h)
	if prefix == "necromancer": # one strip for idle and run: the walk needs help
		_rig.bob = 6.0
		_rig.breathe = 0.03
		_rig.lean_max = 0.2
	if enemy_type == EnemyType.CHASER:
		_windup = WINDUP.new(BITE_WINDUP)
	else:
		_windup = WINDUP.new(BOSS_WINDUP if is_boss else SHOT_WINDUP)
	hp_bar.position.y = -half_h - 8.0
	hp_bar.z_index = 10
	add_to_group("enemy")
	_player = get_tree().get_first_node_in_group("player")


func _set_body(size: Vector2) -> void:
	var shape := RectangleShape2D.new() # new resource: the scene's one is shared
	shape.size = size
	$CollisionShape2D.shape = shape


func _physics_process(delta: float) -> void:
	if dead or _player == null or not is_instance_valid(_player):
		velocity = Vector2.ZERO
		return
	var to := _player.global_position - global_position
	var dist := to.length()
	var dir := to / dist if dist > 0.0 else Vector2.ZERO
	_timer = maxf(_timer - delta, 0.0)

	var nav = get_parent().nav
	var body_half := BOSS_BODY.x * 0.5 if is_boss else (ELITE_BODY.x * 0.5 if is_elite else 14.0)
	if enemy_type == EnemyType.CHASER:
		velocity = nav.steer(global_position, _player.global_position, body_half) * move_speed
		# the tell starts while still closing in, so an uninterrupted bite lands on time
		var reach := ELITE_CONTACT if is_elite else CONTACT_RANGE
		_windup.tick(delta, dist <= reach + move_speed * (BITE_WINDUP + 0.05), _timer)
		if dist <= reach and _timer <= 0.0 and _windup.ready():
			_timer = TUNING.CONTACT_COOLDOWN / tempo
			_strike(dir * 14.0)
			_player.take_hit(1)
	else:
		var sees: bool = not nav.blocked(global_position, _player.global_position, 5.0)
		if dist > SHOOT_MAX or not sees:
			velocity = nav.steer(global_position, _player.global_position, body_half) * move_speed
		elif dist < SHOOT_MIN:
			velocity = -dir * move_speed
		else:
			velocity = Vector2.ZERO
		var can_shoot := sees and dist <= SHOOT_MAX + 100.0
		_windup.tick(delta, can_shoot, _timer)
		if can_shoot and _timer <= 0.0 and _windup.ready():
			_strike(-dir * 8.0)
			_timer = (TUNING.BOSS_SHOOT_INTERVAL if is_boss else TUNING.SHOOT_INTERVAL) / tempo
			var speed := TUNING.BOLT_SPEED * tempo
			var aim := _aim_at(speed)
			if is_boss:
				for a in [-0.3, 0.0, 0.3]:
					get_parent().spawn_enemy_bolt(global_position, aim.rotated(a), speed)
			else:
				get_parent().spawn_enemy_bolt(global_position, aim, speed)
	visual.flip_h = to.x < 0.0
	visual.play("run" if velocity != Vector2.ZERO else "idle")
	_show_windup()
	_rig.update(delta, velocity / move_speed)
	velocity += _knock
	_knock = _knock.move_toward(Vector2.ZERO, 1400.0 * delta)
	move_and_slide()


## Crouch and blink while winding up; the last blink is held until the attack goes off.
func _show_windup() -> void:
	var p: float = _windup.progress()
	_rig.crouch = p
	var lit := p > 0.0 and (p >= 1.0 or int(p * 5.0) % 2 == 0)
	(visual.material as ShaderMaterial).set_shader_parameter("warn", 0.7 if lit else 0.0)


## Release: the squash springs out and the sprite lunges (bite) or kicks back (shot).
func _strike(shove: Vector2) -> void:
	_windup.reset()
	_rig.punch(Vector2(0.78, 1.28))
	_rig.shove = shove


## Toward where the player will be, by `lead`. A dash is not extrapolated.
func _aim_at(bolt_speed: float) -> Vector2:
	var run: Vector2 = (_player.velocity as Vector2).limit_length(_player.SPEED)
	var flight := global_position.distance_to(_player.global_position) / bolt_speed
	return global_position.direction_to(_player.global_position + run * flight * lead)


## src: world position of the hit source (knockback pushes away from it).
func take_damage(result: Dictionary, src: Vector2 = Vector2.INF) -> void:
	if dead:
		return
	hp -= result.final_damage
	hp_bar.value = maxi(hp, 0)
	var big: bool = result.was_boosted or result.was_vuln
	var col := Color.WHITE
	if big:
		col = Color(1.0, 0.85, 0.2)
	elif result.was_resisted:
		col = Color(0.6, 0.6, 0.6)
	var ratio: float = result.get("charm_ratio", 1.0)
	var font := 20
	if result.was_vuln:
		font = 34
		col = Color(1.0, 0.95, 0.35)
	elif ratio >= 1.5:
		font = 30
	elif big:
		font = 24
	if result.was_vuln and ratio >= 1.5:
		font = 42 # charms and weakness together
	get_parent().fx.number(global_position + Vector2(0, -44), str(result.final_damage), col, font)
	_flash()
	_rig.punch(Vector2(1.2, 0.82) if big else Vector2(1.1, 0.9))
	if src.is_finite():
		var away := global_position - src
		if away.length_squared() > 0.001:
			_knock = away.normalized() * (260.0 if big else 180.0)
	if hp <= 0:
		dead = true
		get_parent().fx.death(visual, global_position + Vector2(0, _foot), _blood, is_boss or is_elite)
		died.emit()
		queue_free()


func _flash() -> void:
	var mat: ShaderMaterial = visual.material
	mat.set_shader_parameter("flash", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("flash", v), 1.0, 0.0, 0.08)
