extends Node2D

const BOLT_SPEED := 900.0
const BOLT_LIFE := 0.6
const MELEE_LIFE := 0.12
const MELEE_REACH := 60.0
const ENEMY_BOLT_SPEED := 260.0
const ENEMY_BOLT_LIFE := 3.0

@onready var deck = $DeckManager
@onready var player: CharacterBody2D = $Player

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var room_kills := 0
var current_room := 1
var enemies_alive := 0
var _reward_open := false
var _reward_options: Array = []
var _pending_weapon: WeaponCard
var last_fired_type := -1
var _cooldown := 0.0
var _attacks: Array[Dictionary] = []
var _enemy_bolts: Array[Dictionary] = []


func _ready() -> void:
	var lucky := Charm.new()
	lucky.charm_name = "Lucky Coin"
	lucky.description = "+3 damage on your last shot with a card."
	lucky.effect_type = Charm.EffectType.LAST_SHOT_FLAT
	lucky.value = 3.0
	var whetstone := Charm.new()
	whetstone.charm_name = "Whetstone Ring"
	whetstone.description = "x2 damage when switching damage type."
	whetstone.effect_type = Charm.EffectType.SWAP_MULT
	whetstone.value = 2.0
	var starting_charms: Array[Charm] = [lucky, whetstone]
	player.charms = starting_charms
	$HUD/RewardOverlay/Center/Box/Pick1.pressed.connect(_pick.bind(0))
	$HUD/RewardOverlay/Center/Box/Pick2.pressed.connect(_pick.bind(1))
	$HUD/RewardOverlay/Center/Box/Pick3.pressed.connect(_pick.bind(2))
	for i in 3:
		$HUD/RewardOverlay/Center/Box/SlotBox.get_node("Slot%d" % (i + 1)).pressed.connect(_equip_pending.bind(i))
	$HUD/RewardOverlay/Center/Box/SlotBox/Cancel.pressed.connect(_hide_slot_step)
	_spawn_room()


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if player.hp <= 0 or _reward_open:
		return

	if Input.is_action_just_pressed("slot_1"):
		deck.set_active(0)
	if Input.is_action_just_pressed("slot_2"):
		deck.set_active(1)
	if Input.is_action_just_pressed("slot_3"):
		deck.set_active(2)
	if Input.is_action_just_pressed("discard_card"):
		deck.start_reload(deck.active_slot)
	if Input.is_action_pressed("attack") and _cooldown <= 0.0:
		_try_fire()

	_update_attacks(delta)
	_update_enemy_bolts(delta)


func spawn_enemy_bolt(pos: Vector2, dir: Vector2) -> void:
	var rect := ColorRect.new()
	rect.color = Color(0.8, 0.4, 1.0)
	rect.size = Vector2(10, 10)
	add_child(rect)
	rect.global_position = pos - rect.size * 0.5
	_enemy_bolts.append({"node": rect, "vel": dir * ENEMY_BOLT_SPEED, "life": ENEMY_BOLT_LIFE})


func _try_fire() -> void:
	var slot: int = deck.active_slot
	var is_last: bool = deck.charges[slot] == 1
	var card: WeaponCard = deck.fire()
	if card == null:
		return
	_cooldown = 1.0 / maxf(card.fire_rate, 0.01)

	var shot := {
		"base": card.base_damage,
		"dtype": card.damage_type,
		"is_last": is_last,
		"swapped": last_fired_type != -1 and last_fired_type != card.damage_type,
	}
	last_fired_type = card.damage_type

	var origin: Vector2 = player.global_position
	var dir := (get_global_mouse_position() - origin).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT

	match card.attack_style:
		WeaponCard.AttackStyle.MELEE_SLASH:
			_spawn_melee(origin, dir, shot)
		WeaponCard.AttackStyle.PROJECTILE:
			_spawn_bolt(origin, dir, shot)
		WeaponCard.AttackStyle.SPREAD:
			for a in [-0.3, 0.0, 0.3]:
				_spawn_bolt(origin, dir.rotated(a), shot)


func _spawn_melee(origin: Vector2, dir: Vector2, shot: Dictionary) -> void:
	var rect := ColorRect.new()
	rect.color = Color(0.92, 0.92, 0.92, 0.9)
	rect.size = Vector2(MELEE_REACH, 12)
	rect.pivot_offset = Vector2(0, 6)
	rect.rotation = dir.angle()
	add_child(rect)
	rect.global_position = origin + dir * 24.0 - rect.pivot_offset
	_attacks.append({"node": rect, "vel": Vector2.ZERO, "life": MELEE_LIFE})
	for e in _live_enemies():
		var to: Vector2 = e.global_position - origin
		if to.length() <= MELEE_REACH + 14.0 and to.normalized().dot(dir) > 0.6:
			_apply_hit(e, shot)


func _spawn_bolt(origin: Vector2, dir: Vector2, shot: Dictionary) -> void:
	var rect := ColorRect.new()
	rect.color = Color(1.0, 0.85, 0.3)
	rect.size = Vector2(16, 6)
	rect.pivot_offset = rect.size * 0.5
	rect.rotation = dir.angle()
	add_child(rect)
	rect.global_position = origin + dir * 24.0 - rect.pivot_offset
	_attacks.append({"node": rect, "vel": dir * BOLT_SPEED, "life": BOLT_LIFE, "shot": shot})


func _apply_hit(enemy: Node, shot: Dictionary) -> void:
	var ctx := {
		"is_last_shot": shot.is_last,
		"swapped_type": shot.swapped,
		"room_kills": room_kills,
		"resistances": enemy.resistances,
		"vulnerabilities": enemy.vulnerabilities,
	}
	var result := DamageCalc.calculate(shot.base, shot.dtype, player.charms, ctx)
	enemy.take_damage(result)


func _live_enemies() -> Array:
	var out: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead:
			out.append(e)
	return out


func _on_enemy_died() -> void:
	room_kills += 1
	enemies_alive -= 1
	if enemies_alive <= 0:
		_open_reward()


func _update_attacks(delta: float) -> void:
	for i in range(_attacks.size() - 1, -1, -1):
		var a := _attacks[i]
		var node: ColorRect = a["node"]
		a["life"] -= delta
		node.global_position += a["vel"] * delta
		if a.has("shot"):
			var c: Vector2 = node.global_position + node.pivot_offset
			for e in _live_enemies():
				if c.distance_to(e.global_position) < 22.0:
					_apply_hit(e, a["shot"])
					a["life"] = 0.0
					break
		if a["life"] <= 0.0:
			node.queue_free()
			_attacks.remove_at(i)


func _update_enemy_bolts(delta: float) -> void:
	for i in range(_enemy_bolts.size() - 1, -1, -1):
		var b := _enemy_bolts[i]
		var node: ColorRect = b["node"]
		b["life"] -= delta
		node.global_position += b["vel"] * delta
		var hit := node.global_position.distance_to(player.global_position) < 18.0
		if hit:
			player.take_hit(1)
		if hit or b["life"] <= 0.0:
			node.queue_free()
			_enemy_bolts.remove_at(i)


func _spawn_room() -> void:
	enemies_alive = 0
	if current_room % 3 == 0:
		var bt: Array[int] = _random_types(2)
		var boss_res: Array[int] = [bt[0]]
		var boss_vuln: Array[int] = [bt[1]]
		_spawn_enemy(1, 24, 70.0, boss_res, boss_vuln, true)
		_spawn_enemy(0, 6, 90.0, _random_types(1), _random_types(1), false)
	elif current_room <= 2:
		var res: Array[int] = [1]
		var vuln: Array[int] = [2]
		for i in 2 + randi() % 2:
			_spawn_enemy(0, 6, 90.0, [], vuln, false)
		_spawn_enemy(1, 8, 60.0, res, [], false)
	else:
		var n := mini(7, 3 + int((current_room - 1) / 2.0))
		for i in n:
			var t: Array[int] = _random_types(2)
			var r: Array[int] = [t[0]]
			var v: Array[int] = [t[1]]
			if i == 0:
				_spawn_enemy(1, 8, 60.0, r, v, false)
			else:
				_spawn_enemy(0, 6, 90.0, r, v, false)


func _spawn_enemy(type: int, hp: int, speed: float, res: Array[int], vuln: Array[int], boss: bool) -> void:
	var e = ENEMY_SCENE.instantiate()
	e.enemy_type = type
	e.max_hp = hp
	e.move_speed = speed
	e.resistances = res
	e.vulnerabilities = vuln
	e.is_boss = boss
	e.position = _random_pos()
	add_child(e)
	e.died.connect(_on_enemy_died)
	enemies_alive += 1


func _random_pos() -> Vector2:
	for i in 20:
		var pos := Vector2(randf_range(-600.0, 600.0), randf_range(-420.0, 420.0))
		if pos.distance_to(player.global_position) > 220.0:
			return pos
	return Vector2(400, -300)


func _random_types(count: int) -> Array[int]:
	var pool: Array[int] = []
	for i in 13:
		pool.append(i)
	pool.shuffle()
	var out: Array[int] = []
	for i in count:
		out.append(pool[i])
	return out


func _open_reward() -> void:
	_reward_open = true
	for b in _enemy_bolts:
		b["node"].queue_free()
	_enemy_bolts.clear()

	var weapons: Array[WeaponCard] = ContentPool.draftable_weapons()
	var w: WeaponCard = weapons.pick_random()
	var owned: Array = []
	for c in player.charms:
		owned.append(c.charm_name)
	var avail: Array[Charm] = []
	for c in ContentPool.draftable_charms():
		if not owned.has(c.charm_name):
			avail.append(c)

	var box := $HUD/RewardOverlay/Center/Box
	_reward_options = [{"kind": "weapon", "item": w}]
	box.get_node("Pick1").text = "+ Weapon: %s (%s, %d dmg, %d charges)" % [w.card_name, WeaponCard.DamageType.keys()[w.damage_type].capitalize(), w.base_damage, w.max_charges]
	if player.charms.size() < 5 and not avail.is_empty():
		var ch: Charm = avail.pick_random()
		_reward_options.append({"kind": "charm", "item": ch})
		box.get_node("Pick2").text = "+ Charm: %s (%s)" % [ch.charm_name, ch.description]
	else:
		_reward_options.append({"kind": "max_hp"})
		box.get_node("Pick2").text = "+3 Max HP and heal 3"
	_reward_options.append({"kind": "heal"})
	box.get_node("Pick3").text = "Heal +2 HP"
	$HUD/RewardOverlay.visible = true


func _pick(i: int) -> void:
	if not _reward_open:
		return
	var opt: Dictionary = _reward_options[i]
	match opt.kind:
		"weapon":
			_show_slot_step(opt.item)
			return
		"charm":
			player.charms.append(opt.item)
		"max_hp":
			player.max_hp += 3
			player.hp += 3
		"heal":
			player.hp = mini(player.hp + 2, player.max_hp)
	_finish_reward()


func _finish_reward() -> void:
	_reward_open = false
	$HUD/RewardOverlay.visible = false
	current_room += 1
	room_kills = 0
	_spawn_room()


func _show_slot_step(w: WeaponCard) -> void:
	_pending_weapon = w
	var box := $HUD/RewardOverlay/Center/Box
	box.get_node("Title").visible = false
	for n in ["Pick1", "Pick2", "Pick3"]:
		box.get_node(n).visible = false
	box.get_node("SlotBox").visible = true
	var match_slot := -1
	for i in 3:
		if deck.hand[i].damage_type == w.damage_type:
			match_slot = i
	for i in 3:
		var b: Button = box.get_node("SlotBox/Slot%d" % (i + 1))
		b.text = "Slot %d: %s" % [i + 1, deck.hand[i].card_name]
		b.disabled = match_slot != -1 and i != match_slot


func _hide_slot_step() -> void:
	_pending_weapon = null
	var box := $HUD/RewardOverlay/Center/Box
	box.get_node("SlotBox").visible = false
	box.get_node("Title").visible = true
	for n in ["Pick1", "Pick2", "Pick3"]:
		box.get_node(n).visible = true


func _equip_pending(slot: int) -> void:
	if _pending_weapon == null or not deck.equip(slot, _pending_weapon):
		return
	_hide_slot_step()
	_finish_reward()
