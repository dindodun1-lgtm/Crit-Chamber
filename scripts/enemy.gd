extends CharacterBody2D

signal died

enum EnemyType { CHASER, SHOOTER }

@export var enemy_type: EnemyType = EnemyType.CHASER
@export var max_hp: int = 6
@export var move_speed: float = 90.0
@export var resistances: Array[int] = [] # WeaponCard.DamageType values
@export var vulnerabilities: Array[int] = []
@export var is_boss := false

const CONTACT_RANGE := 26.0
const CONTACT_COOLDOWN := 1.0
const SHOOT_INTERVAL := 2.0
const SHOOT_MIN := 200.0
const SHOOT_MAX := 320.0

var hp: int
var dead := false
var _player: Node2D
var _timer := 0.0
var _knock := Vector2.ZERO

@onready var visual: ColorRect = $Visual
@onready var hp_bar: ProgressBar = $HPBar


func _ready() -> void:
	hp = max_hp
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	visual.color = Color(0.85, 0.2, 0.2) if enemy_type == EnemyType.CHASER else Color(0.6, 0.3, 0.9)
	if is_boss:
		visual.pivot_offset = Vector2(14, 14)
		visual.scale = Vector2(2, 2)
	add_to_group("enemy")
	_player = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void:
	if dead or _player == null or not is_instance_valid(_player):
		velocity = Vector2.ZERO
		return
	var to := _player.global_position - global_position
	var dist := to.length()
	var dir := to / dist if dist > 0.0 else Vector2.ZERO
	_timer = maxf(_timer - delta, 0.0)

	if enemy_type == EnemyType.CHASER:
		velocity = dir * move_speed
		if dist <= CONTACT_RANGE and _timer <= 0.0:
			_timer = CONTACT_COOLDOWN
			_player.take_hit(1)
	else:
		if dist > SHOOT_MAX:
			velocity = dir * move_speed
		elif dist < SHOOT_MIN:
			velocity = -dir * move_speed
		else:
			velocity = Vector2.ZERO
		if _timer <= 0.0 and dist <= SHOOT_MAX + 100.0:
			_timer = SHOOT_INTERVAL
			if is_boss:
				for a in [-0.3, 0.0, 0.3]:
					get_parent().spawn_enemy_bolt(global_position, dir.rotated(a))
			else:
				get_parent().spawn_enemy_bolt(global_position, dir)
	velocity += _knock
	_knock = _knock.move_toward(Vector2.ZERO, 1400.0 * delta)
	move_and_slide()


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
	_spawn_number(str(result.final_damage), col, big)
	_flash()
	if src.is_finite():
		var away := global_position - src
		if away.length_squared() > 0.001:
			_knock = away.normalized() * (260.0 if big else 180.0)
	if hp <= 0:
		dead = true
		died.emit()
		queue_free()


func _flash() -> void:
	visual.modulate = Color(4, 4, 4, 1)
	var tw := create_tween()
	tw.tween_property(visual, "modulate", Color.WHITE, 0.08)


func _spawn_number(text: String, col: Color, big: bool) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.modulate = col
	lbl.position = global_position + Vector2(-8, -44)
	get_parent().add_child(lbl)
	lbl.reset_size()
	lbl.pivot_offset = lbl.size * 0.5
	var peak := 1.6 if big else 1.25
	lbl.scale = Vector2(0.4, 0.4)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "scale", Vector2(peak, peak), 0.08).set_trans(Tween.TRANS_BACK)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.1)
	tw.tween_property(lbl, "position:y", lbl.position.y - 30.0, 0.6)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.6).set_delay(0.18)
	tw.tween_callback(lbl.queue_free)
