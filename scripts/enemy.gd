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
	move_and_slide()


func take_damage(result: Dictionary) -> void:
	if dead:
		return
	hp -= result.final_damage
	hp_bar.value = maxi(hp, 0)
	var col := Color.WHITE
	if result.was_boosted or result.was_vuln:
		col = Color(1.0, 0.85, 0.2)
	elif result.was_resisted:
		col = Color(0.6, 0.6, 0.6)
	_spawn_number(str(result.final_damage), col)
	if hp <= 0:
		dead = true
		died.emit()
		queue_free()


func _spawn_number(text: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.modulate = col
	lbl.position = global_position + Vector2(-8, -44)
	get_parent().add_child(lbl)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y - 30.0, 0.6)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.6)
	tw.tween_callback(lbl.queue_free)
