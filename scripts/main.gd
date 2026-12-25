extends Node2D

const BOLT_SPEED := 900.0
const BOLT_LIFE := 0.6
const MELEE_REACH := 60.0
const FAST_RATE := 3.0 # shots per second
const ENEMY_BOLT_LIFE := 3.0
const ENEMY_BOLT_REACH := 20.0 # bolt centre to player centre

@onready var deck = $DeckManager
@onready var player: CharacterBody2D = $Player

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const WALL_TILES := preload("res://scripts/wall_tiles.gd")
const RUN_MAP := preload("res://scripts/run_map.gd")
const MAP_SCREEN := preload("res://scripts/map_screen.gd")
const NODE_SCREENS := preload("res://scripts/node_screens.gd")
const ROOM_LAYOUTS := preload("res://scripts/room_layouts.gd")
const ROOM_NAV := preload("res://scripts/room_nav.gd")
const ROOM_THEMES := preload("res://scripts/room_themes.gd")
const ROOM_DECOR := preload("res://scripts/room_decor.gd")
const ROOM_SETS := preload("res://scripts/room_sets.gd")
const ROOM_SET := preload("res://scripts/room_set.gd")
const REWARD_SCREEN := preload("res://scripts/reward_screen.gd")
const ACT_SCALING := preload("res://scripts/act_scaling.gd")
const UI := preload("res://scripts/ui.gd")
const ROOM_SOLID := preload("res://scripts/room_solid.gd")
const CUTSCENE := preload("res://scripts/cutscene.gd")
const FX := preload("res://scripts/fx.gd")
const ENEMY_BOLT_COLOR := Color(0.8, 0.4, 1.0)

var room_kills := 0
var current_room := 1 # map column, 1-based
var act := 1
var _run_over := false
var _map: Array = []
var _path: Array[int] = []
var _node_type := RUN_MAP.Type.FIGHT
var _in_combat := false
var _map_screen: Control
var _screens: Control
var _reward: ColorRect
var _ambushed := false
var gold := 0
var enemies_alive := 0
var _reward_open := false
var _reward_options: Array = []
var _pending_weapon: WeaponCard
var last_fired_type := -1
var _cooldown := 0.0
var _attacks: Array[Dictionary] = []
var _enemy_bolts: Array[Dictionary] = []
var _camera: Camera2D
var fx: Node2D # effects; also used by enemies
var _trauma := 0.0
var _hitstop_id := 0
var nav := ROOM_NAV.new() # read by enemies
var _layout: Dictionary = {}
var _last_mix := ""
var _fights_done := 0 # fight rooms entered this act
var _waves: Array = [] # enemy groups still to arrive in this room
var waves_total := 0 # read by the wave countdown
var waves_spawned := 0
var wave_time_left := 0.0
var _last_kind := "" # kept across non-fight rooms
var _solid_nodes: Array[Node] = []
var _outer_walls: Array[Rect2] = []
var _wall_bodies: Array[Node2D] = []
var _theme: Dictionary = {}
var _decor: Node2D
var _set: Node2D # props and lights of a non-fight room, else null
var _station_used := false
var _event := 0
var cutscene: Node2D # scenes of a non-fight room, freed with it
var _zoom_tween: Tween

const ARENA_HALF := Vector2(640, 460)
const WALL_T := 40.0
const MENU := "res://scenes/main_menu.tscn"
const CLOSE_UP := 4.0 / 3.0 # 3x art at exactly 4x, so pixels stay even
const BOX_SHIFT := 0.26 # share of the view between its centre and the station when the box is up
const SHAKE_MAX_OFFSET := 14.0
const CAMERA_PAD := Vector2(200, 120) # how far past the walls the view may go


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false


func to_menu() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(MENU)


## The pause sheet is off once the run has ended.
func can_pause() -> bool:
	return player.hp > 0 and not _run_over


func _ready() -> void:
	RenderingServer.set_default_clear_color(UI.VOID)
	_camera = player.get_node("Camera2D")
	player.hurt.connect(add_trauma.bind(0.55))
	player.hurt.connect(Sfx.play.bind("player_hurt"))
	fx = FX.new()
	add_child(fx)
	player.fx = fx
	deck.changed.connect(_show_active_weapon)
	_show_active_weapon()
	y_sort_enabled = true # columns and characters overlap by depth
	_theme = ROOM_THEMES.next()
	_build_arena()
	_load_layout({})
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
	_map_screen = MAP_SCREEN.new()
	_add_screen(_map_screen)
	_map_screen.picked.connect(_enter_node)
	_screens = NODE_SCREENS.new()
	_add_screen(_screens)
	_screens.setup(self)
	_screens.closed.connect(_on_screen_closed)
	_screens.ambush.connect(_start_ambush)
	_reward = REWARD_SCREEN.new()
	$HUD.add_child(_reward)
	_reward.picked.connect(_pick)
	_reward.slot_chosen.connect(_equip_pending)
	var edge := ARENA_HALF + Vector2(WALL_T, WALL_T) + CAMERA_PAD
	_camera.limit_left = int(-edge.x)
	_camera.limit_right = int(edge.x)
	_camera.limit_top = int(-edge.y)
	_camera.limit_bottom = int(edge.y)
	_camera.limit_smoothed = true
	$HUD.build(self)
	_map = RUN_MAP.generate()
	_open_map()


## Screens sit under the Info label and weapon slots so both stay readable.
func _add_screen(screen: Control) -> void:
	$HUD.add_child(screen)
	$HUD.move_child(screen, 0)


func _open_map() -> void:
	_map_screen.open(_map, _path)


func _enter_node(index: int) -> void:
	_map_screen.visible = false
	current_room = _path.size() + 1
	_path.append(index)
	_node_type = _map[current_room - 1][index].type
	match _node_type:
		RUN_MAP.Type.FIGHT, RUN_MAP.Type.BOSS:
			room_kills = 0
			_in_combat = true
			_waves.clear()
			_load_layout(_pick_layout() if _node_type == RUN_MAP.Type.FIGHT else {})
			_place_player()
			_spawn_room()
		RUN_MAP.Type.SHOP:
			_enter_set(ROOM_SETS.shop())
		RUN_MAP.Type.EVENT:
			_event = randi() % 3
			_enter_set([ROOM_SETS.crypt(), ROOM_SETS.shrine(), ROOM_SETS.gambler()][_event])
		RUN_MAP.Type.REST:
			_enter_set(ROOM_SETS.camp(_theme.name))


## Non-fight room: walk to the station and press E to open its choice box.
func _enter_set(layout: Dictionary) -> void:
	_station_used = false
	_load_layout(layout)
	cutscene = CUTSCENE.new()
	_set.add_child(cutscene)
	cutscene.setup(self, _set)
	_place_player()


func _station_ready() -> bool:
	return _set != null and not _station_used and not _map_screen.visible and _set.in_reach(player.global_position)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_E and _station_ready():
		_open_station()


func _open_station() -> void:
	_station_used = true
	player.set_physics_process(false)
	match _node_type:
		RUN_MAP.Type.SHOP:
			await cutscene.shop_intro()
		RUN_MAP.Type.EVENT:
			await cutscene.intro(_event)
		RUN_MAP.Type.REST:
			await cutscene.camp_intro()
	match _node_type:
		RUN_MAP.Type.SHOP:
			_screens.open_shop()
		RUN_MAP.Type.EVENT:
			_screens.open_event(_event)
		RUN_MAP.Type.REST:
			_screens.open_rest()


## Zoomed in on the station for the whole visit: centred while a cutscene has the screen,
## else shifted left so the choice box fits beside it. Only _leave_station zooms back out.
func frame_station(centered: bool) -> void:
	var beside_box := Vector2.ZERO if centered else Vector2(get_viewport_rect().size.x * BOX_SHIFT / CLOSE_UP, 0)
	_camera.position = _set.station_pos() + Vector2(0, -40) + beside_box - player.global_position
	_zoom_to(CLOSE_UP)


func _zoom_to(zoom: float) -> void:
	if _zoom_tween != null:
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.tween_property(_camera, "zoom", Vector2(zoom, zoom), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _leave_station() -> void:
	_zoom_to(1.0)
	player.set_physics_process(true)
	_camera.position = Vector2.ZERO


func _on_screen_closed() -> void:
	_leave_station()
	_open_map()


## Cursed chest: one enemy, then straight back to the map with no reward.
func _start_ambush() -> void:
	_leave_station()
	_ambushed = true
	room_kills = 0
	enemies_alive = 0
	_in_combat = true
	_spawn_enemy(0, 8, ACT_SCALING.CHASER_SPEED, _random_types(1), [], false)
	fx.arrive(_live_enemies()[-1].global_position)


## Deferred from the last kill, so it never clears arrays that are being iterated.
func _end_combat() -> void:
	_in_combat = false
	_waves.clear()
	for a in _attacks:
		a["node"].queue_free()
	_attacks.clear()
	for b in _enemy_bolts:
		b["node"].queue_free()
	_enemy_bolts.clear()
	if player.hp <= 0:
		return
	if _ambushed:
		_ambushed = false
		_open_map()
	elif _node_type == RUN_MAP.Type.BOSS:
		_run_over = true
		_clear_act()
	else:
		var earned := ACT_SCALING.gold(randi_range(20, 30), act)
		gold += earned
		_open_reward("Room Cleared! +%d gold. Choose a reward" % earned)


func _clear_act() -> void:
	player.set_physics_process(false)
	var victory := act == ACT_SCALING.FINAL_ACT
	$HUD.show_end("VICTORY" if victory else "ACT %d CLEARED" % act,
		"All %d acts conquered. The dungeon goes on, if you dare." % act if victory else "Descending heals 2 HP. You keep your weapons, charms and gold.",
		[
			{"text": "Descend to Act %d%s" % [act + 1, " (endless)" if victory else ""], "action": _descend},
			{"text": "Main Menu", "action": to_menu},
		])


## Next act: same build, new theme and map, back to the first column.
func _descend() -> void:
	$HUD.end_screen.visible = false
	act += 1
	_run_over = false
	player.hp = mini(player.hp + 2, player.max_hp)
	player.set_physics_process(true)
	_theme = ROOM_THEMES.next()
	_path.clear()
	current_room = 1
	_last_kind = ""
	_last_mix = ""
	_fights_done = 0
	_load_layout({})
	_place_player()
	_map = RUN_MAP.generate()
	_open_map()


func _process(delta: float) -> void:
	_update_shake(delta)
	player.reloading = deck.reload_left[deck.active_slot] > 0.0
	if _set != null:
		_set.show_prompt(_station_ready(), player.global_position)
	_cooldown = maxf(_cooldown - delta, 0.0)
	if player.hp <= 0 or _map_screen.visible or _screens.visible or _reward.visible:
		return
	# weapons can be swapped while walking a shop or campsite too
	if Input.is_action_just_pressed("swap_weapon"):
		deck.swap()
	if Input.is_action_just_pressed("slot_1"):
		deck.set_active(0)
	if Input.is_action_just_pressed("slot_2"):
		deck.set_active(1)
	if not _in_combat:
		return
	if not _waves.is_empty():
		wave_time_left -= delta
		if wave_time_left <= 0.0:
			_spawn_wave()
	if Input.is_action_just_pressed("discard_card"):
		deck.start_reload(deck.active_slot)
	if Input.is_action_pressed("attack") and _cooldown <= 0.0:
		_try_fire()

	_update_attacks(delta)
	_update_enemy_bolts(delta)


func _show_active_weapon() -> void:
	player.set_weapon(deck.hand[deck.active_slot])


func spawn_enemy_bolt(pos: Vector2, dir: Vector2, speed: float) -> void:
	var rect := ColorRect.new()
	rect.color = ENEMY_BOLT_COLOR
	rect.size = Vector2(10, 10)
	add_child(rect)
	rect.global_position = pos - rect.size * 0.5
	_enemy_bolts.append({"node": rect, "last": pos, "vel": dir * speed, "life": ENEMY_BOLT_LIFE})


func _try_fire() -> void:
	var slot: int = deck.active_slot
	var is_last: bool = deck.charges[slot] == 1
	var card: WeaponCard = deck.fire()
	if card == null:
		return
	_cooldown = card.shot_interval()
	Sfx.play("shot")
	add_trauma(0.12 * minf(1.0, 2.0 / card.fire_rate)) # fast weapons must not shake forever

	var shot := {
		"base": card.base_damage,
		"dtype": card.damage_type,
		"color": WeaponCard.color_for(card.damage_type),
		"is_last": is_last,
		"fast": card.fire_rate >= FAST_RATE, # no hitstop on plain hits
		"swapped": last_fired_type != -1 and last_fired_type != card.damage_type,
	}
	last_fired_type = card.damage_type

	var origin: Vector2 = player.global_position
	var dir := (get_global_mouse_position() - origin).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT

	var melee := card.attack_style == WeaponCard.AttackStyle.MELEE_SLASH
	if not melee:
		fx.muzzle(player.muzzle(dir), dir, shot.color)
	match card.attack_style:
		WeaponCard.AttackStyle.MELEE_SLASH:
			_spawn_melee(origin, dir, shot)
		WeaponCard.AttackStyle.PROJECTILE:
			_spawn_bolt(origin, dir, shot)
		WeaponCard.AttackStyle.SPREAD:
			for a in [-0.3, 0.0, 0.3]:
				_spawn_bolt(origin, dir.rotated(a), shot)
	player.play_attack(melee, card.shot_interval())


func _spawn_melee(origin: Vector2, dir: Vector2, shot: Dictionary) -> void:
	var reach := MELEE_REACH + 24.0
	var clear := nav.hit_t(origin, origin + dir * reach) * reach
	fx.slash(origin, dir, shot.color, player.swing_side() < 0.0, minf(reach - clear, 36.0))
	if clear < reach - 0.5:
		fx.impact(origin + dir * clear, -dir, shot.color)
	for e in _live_enemies():
		var to: Vector2 = e.global_position - origin
		if to.length() <= MELEE_REACH + e.hit_radius - 8.0 and to.normalized().dot(dir) > 0.6 and not nav.blocked(origin, e.global_position):
			fx.impact(e.global_position - to.normalized() * e.hit_radius * 0.5, to.normalized(), shot.color, true)
			_apply_hit(e, shot, origin)


func _spawn_bolt(origin: Vector2, dir: Vector2, shot: Dictionary) -> void:
	var rect := ColorRect.new()
	rect.color = shot.color
	rect.size = Vector2(16, 6)
	rect.pivot_offset = rect.size * 0.5
	rect.rotation = dir.angle()
	add_child(rect)
	rect.global_position = origin + dir * 24.0 - rect.pivot_offset
	_attacks.append({"node": rect, "last": origin, "vel": dir * BOLT_SPEED, "life": BOLT_LIFE, "shot": shot})


func _apply_hit(enemy: Node, shot: Dictionary, src: Vector2) -> void:
	var ctx := {
		"is_last_shot": shot.is_last,
		"swapped_type": shot.swapped,
		"room_kills": room_kills,
		"resistances": enemy.resistances,
		"vulnerabilities": enemy.vulnerabilities,
	}
	var result := DamageCalc.calculate(shot.base, shot.dtype, player.charms, ctx)
	enemy.take_damage(result, src)
	if not result.charms_fired.is_empty():
		$HUD.charms_fired(result.charms_fired)
	Sfx.play("enemy_death" if enemy.dead else "hit")
	var big: bool = result.was_boosted or result.was_vuln
	if enemy.dead:
		add_trauma(0.5)
		_hitstop(0.04)
	else:
		add_trauma(0.1)
		if big and not shot.get("fast", false):
			_hitstop(0.035)


## Hitstop: real-time timer (ignore_time_scale) so time_scale always returns to 1.0.
func _hitstop(sec: float) -> void:
	Engine.time_scale = 0.08
	_hitstop_id += 1
	var id := _hitstop_id
	get_tree().create_timer(sec, true, false, true).timeout.connect(func():
		if id == _hitstop_id:
			Engine.time_scale = 1.0
	)


func add_trauma(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func _update_shake(delta: float) -> void:
	_trauma = maxf(_trauma - delta * 2.2, 0.0)
	var s := _trauma * _trauma
	if s <= 0.0:
		_camera.offset = Vector2.ZERO
	else:
		_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * SHAKE_MAX_OFFSET * s


func _build_arena() -> void:
	var hx := ARENA_HALF.x
	var hy := ARENA_HALF.y
	var t := WALL_T
	var rects := [
		Rect2(-hx - t, -hy - t, 2.0 * (hx + t), t),
		Rect2(-hx - t, hy, 2.0 * (hx + t), t),
		Rect2(-hx - t, -hy, t, 2.0 * hy),
		Rect2(hx, -hy, t, 2.0 * hy),
	]
	_outer_walls.assign(rects)
	for r: Rect2 in rects:
		var body := StaticBody2D.new()
		body.name = "Wall"
		body.z_index = -1 # sprites overlap walls, not under them
		body.position = r.get_center()
		var cs := CollisionShape2D.new()
		var shp := RectangleShape2D.new()
		shp.size = r.size
		cs.shape = shp
		body.add_child(cs)
		body.add_child(_wall_visual(r))
		add_child(body)
		_wall_bodies.append(body)
	_decor = ROOM_DECOR.new()
	add_child(_decor)


## Never the same kind twice running; the first two columns stay easy.
func _pick_layout() -> Dictionary:
	var options: Array[Dictionary] = []
	for l in ROOM_LAYOUTS.all():
		if current_room <= 2 and not l.kind in ["open", "pillars"]:
			continue
		if l.kind != _last_kind:
			options.append(l)
	var picked: Dictionary = options.pick_random()
	_last_kind = picked.kind
	return picked


## Swaps the room's solids; {} is the empty arena.
func _load_layout(layout: Dictionary) -> void:
	for n in _solid_nodes:
		remove_child(n)
		n.queue_free()
	_solid_nodes.clear()
	if _set != null:
		remove_child(_set)
		_set.queue_free()
		_set = null
	fx.clear()
	_layout = layout
	var rects: Array[Rect2] = []
	for s: Dictionary in layout.get("solids", []):
		var body: StaticBody2D = ROOM_SOLID.new()
		body.rect = s.rect
		body.position = s.rect.get_center() # before add_child, or physics sees it at the origin for a frame
		body.kind = s.kind
		body.tint = layout.get("look", {}).get("wall_tint", _theme.wall_tint)
		add_child(body)
		_solid_nodes.append(body)
		rects.append(s.rect)
	nav.setup(rects, _outer_walls)
	if layout.has("station"):
		_set = ROOM_SET.new()
		add_child(_set)
		_set.setup(layout)
	_apply_theme()


## Same theme all act; floor pattern and wall art are rerolled for every room.
func _apply_theme() -> void:
	var look: Dictionary = _theme.merged(_layout.get("look", {}), true)
	$Floor.setup(look, randi() % 1000)
	for w in _wall_bodies:
		w.modulate = look.wall_tint
	var faces: Array[Rect2] = [_outer_walls[0]]
	var rects: Array[Rect2] = []
	for s: Dictionary in _layout.get("solids", []):
		rects.append(s.rect)
		if s.kind == "wall":
			faces.append(s.rect)
	rects.append(_outer_walls[1])
	_decor.setup(look, faces, rects)


func _place_player() -> void:
	player.global_position = _layout.get("spawn", Vector2.ZERO)
	_camera.reset_smoothing()


## Tiled 0x72 wall: stone face texture repeated across the span, drawn at 3x.
func _wall_visual(r: Rect2) -> Node2D:
	var node: Node2D = WALL_TILES.new()
	node.set("rect_size", r.size)
	node.set("inward", -r.get_center().normalized())
	return node


func _live_enemies() -> Array:
	var out: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.dead:
			out.append(e)
	return out


func _on_enemy_died() -> void:
	room_kills += 1
	enemies_alive -= 1
	if enemies_alive <= 0 and _waves.is_empty():
		_end_combat.call_deferred()


func _update_attacks(delta: float) -> void:
	for i in range(_attacks.size() - 1, -1, -1):
		var a := _attacks[i]
		var node: ColorRect = a["node"]
		a["life"] -= delta
		node.global_position += a["vel"] * delta
		if a.has("shot"):
			var c: Vector2 = node.global_position + node.pivot_offset
			# swept from the last position, so a fast bolt can't skip through a solid
			var t := nav.hit_t(a["last"], c)
			var heading: Vector2 = (a["vel"] as Vector2).normalized()
			if t < 1.0:
				c = (a["last"] as Vector2).lerp(c, t)
				a["life"] = 0.0
				fx.impact(c, -heading, a["shot"].color)
			fx.trail(a["last"], c, a["shot"].color)
			a["last"] = c
			for e in _live_enemies():
				if c.distance_to(e.global_position) < e.hit_radius:
					fx.impact(c, heading, a["shot"].color, true)
					_apply_hit(e, a["shot"], c)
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
		var c: Vector2 = node.global_position + node.size * 0.5
		if nav.blocked(b["last"], c):
			b["life"] = 0.0
			fx.impact(b["last"], -(b["vel"] as Vector2).normalized(), ENEMY_BOLT_COLOR)
		b["last"] = c
		var hit: bool = b["life"] > 0.0 and c.distance_to(player.global_position) < ENEMY_BOLT_REACH
		if hit:
			fx.impact(c, (b["vel"] as Vector2).normalized(), ENEMY_BOLT_COLOR, true)
			player.take_hit(1)
		if hit or b["life"] <= 0.0:
			node.queue_free()
			_enemy_bolts.remove_at(i)


func _spawn_room() -> void:
	enemies_alive = 0
	if _node_type == RUN_MAP.Type.BOSS:
		var bt: Array[int] = _random_types(2)
		var boss_res: Array[int] = [bt[0]]
		var boss_vuln: Array[int] = [bt[1]]
		_spawn_enemy(1, 24, ACT_SCALING.BOSS_SPEED, boss_res, boss_vuln, true)
		_spawn_enemy(0, 6, ACT_SCALING.CHASER_SPEED, _random_types(1), _random_types(1), false)
	else:
		var count := ACT_SCALING.fight_enemies(act, _fights_done)
		_fights_done += 1
		var group := _fight_group(count)
		var start := 0
		for size in ACT_SCALING.waves(count):
			_waves.append(group.slice(start, start + size))
			start += size
		waves_total = _waves.size()
		waves_spawned = 0
		_spawn_wave()


## Who is in a fight room, as [type, hp, speed, resist, vuln, elite] entries.
func _fight_group(count: int) -> Array:
	var group: Array = []
	if current_room <= 2: # easy opening: one shooter, fixed resist/weakness
		var res: Array[int] = [1]
		var vuln: Array[int] = [2]
		var none: Array[int] = []
		group.append([1, 8, ACT_SCALING.SHOOTER_SPEED, res, none, false])
		for i in count - 1:
			group.append([0, 6, ACT_SCALING.CHASER_SPEED, none, vuln, false])
		return group
	var mixes: Array[String] = ["pack", "ranged", "elite", "mixed"]
	mixes.erase(_last_mix)
	if count > 4:
		mixes.erase("ranged") # that many shooters at once can't be dodged
	_last_mix = mixes.pick_random()
	var shooters: int = {"pack": 0, "ranged": count, "elite": 0, "mixed": clampi(count / 4, 1, 3)}[_last_mix]
	if _last_mix == "elite":
		group.append(_typed(0, 18, ACT_SCALING.ELITE_SPEED, true))
	for i in shooters:
		group.append(_typed(1, 8, ACT_SCALING.SHOOTER_SPEED))
	while group.size() < count:
		group.append(_typed(0, 6, ACT_SCALING.CHASER_SPEED))
	group.shuffle() # so both waves get a share of each kind
	return group


func wave_pending() -> bool:
	return _in_combat and not _waves.is_empty() and player.hp > 0


func _spawn_wave() -> void:
	if player.hp <= 0 or _waves.is_empty():
		return
	waves_spawned += 1
	wave_time_left = ACT_SCALING.WAVE_SECONDS
	for e: Array in _waves.pop_front():
		_spawn_enemy(e[0], e[1], e[2], e[3], e[4], false, e[5])


## One random resistance and one random vulnerability.
func _typed(type: int, hp: int, speed: float, elite := false) -> Array:
	var t: Array[int] = _random_types(2)
	var r: Array[int] = [t[0]]
	var v: Array[int] = [t[1]]
	return [type, hp, speed, r, v, elite]


func _spawn_enemy(type: int, hp: int, speed: float, res: Array[int], vuln: Array[int], boss: bool, elite := false) -> void:
	var e = ENEMY_SCENE.instantiate()
	e.enemy_type = type
	e.max_hp = ACT_SCALING.enemy_hp(hp, act, boss)
	e.tempo = ACT_SCALING.tempo(act)
	e.lead = ACT_SCALING.lead(act)
	e.move_speed = speed * e.tempo
	e.resistances = res
	e.vulnerabilities = vuln
	e.is_boss = boss
	e.is_elite = elite
	var taken := _live_enemies().map(func(other: Node2D) -> Vector2: return other.position)
	e.position = nav.random_open(player.global_position, 300.0, taken)
	add_child(e)
	e.died.connect(_on_enemy_died)
	enemies_alive += 1


func _random_types(count: int) -> Array[int]:
	var pool: Array[int] = []
	for i in 13:
		pool.append(i)
	pool.shuffle()
	var out: Array[int] = []
	for i in count:
		out.append(pool[i])
	return out


func _open_reward(heading: String) -> void:
	_reward_open = true

	var weapons: Array[WeaponCard] = ContentPool.draftable_weapons()
	# never offer a weapon you carry: taking it would replace it and wipe its upgrades
	var w: WeaponCard = weapons.filter(func(c: WeaponCard) -> bool: return deck.slot_of(c) < 0).pick_random()
	var owned: Array = []
	for c in player.charms:
		owned.append(c.charm_name)
	var avail: Array[Charm] = []
	for c in ContentPool.draftable_charms():
		if not owned.has(c.charm_name):
			avail.append(c)

	_reward_options = [{"kind": "weapon", "item": w}]
	var texts: Array[String] = ["+ Weapon: %s (%s, %d dmg, %d charges)" % [w.card_name, WeaponCard.DamageType.keys()[w.damage_type].capitalize(), w.base_damage, w.max_charges]]
	var held: int = player.charms.size()
	if held < Charm.MAX and not avail.is_empty():
		var ch: Charm = avail.pick_random()
		_reward_options.append({"kind": "charm", "item": ch})
		texts.append("+ Charm: %s (%s)  [Charms %d/%d]" % [ch.charm_name, ch.description, held, Charm.MAX])
	else:
		_reward_options.append({"kind": "max_hp"})
		texts.append("Charms full (%d/%d): no new Charm - take +3 Max HP and heal 3 instead" % [held, Charm.MAX] if held >= Charm.MAX else "+3 Max HP and heal 3")
	_reward_options.append({"kind": "heal"})
	texts.append("Heal +2 HP")
	_reward.open(heading, texts)


func _pick(i: int) -> void:
	if not _reward_open:
		return
	var opt: Dictionary = _reward_options[i]
	match opt.kind:
		"weapon":
			_pending_weapon = opt.item
			_reward.show_slots(deck.hand, opt.item)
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
	Sfx.play("reward_pick")
	_reward_open = false
	_pending_weapon = null
	_reward.visible = false
	_open_map()


func _equip_pending(slot: int) -> void:
	if _pending_weapon == null or not deck.equip(slot, _pending_weapon):
		return
	_finish_reward()
