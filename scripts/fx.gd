@tool
extends Node2D
## All combat effects. Purely visual: nothing here touches hitboxes, damage or time_scale.
## Layers clear on every room load and die with the scene.

const LAYER := preload("res://scripts/fx_layer.gd")
const SLASH := preload("res://assets/fx/slash_arc.png")
const MUZZLE := preload("res://assets/fx/muzzle_flash.png")
const SPARK := preload("res://assets/fx/impact_spark.png")
const DUST := preload("res://assets/fx/dust_puff.png")
const SCUFF := preload("res://assets/fx/floor_scuff.png")

const PX := Sprites.SCALE
const DEPTH := 3000.0 # the parent y-sorts: far below every wall draws first, far above draws last
const MAX_SCUFFS := 24
const SCUFF_LIFE := 7.0
const MAX_NUMBERS := 40
const GHOSTS: Array[Color] = [Color(0.45, 0.95, 1.0, 0.6), Color(1.0, 1.0, 1.0, 0.5)]
const BRASS := Color("facb3e")

var floor_marks: Node2D
var under: Node2D # behind characters, over walls
var under_flat: Node2D # same, silhouettes
var over: Node2D
var over_flat: Node2D
var glow: Node2D # over everything and not dimmed by room lighting; for event scenes
var numbers: Node2D
var _ghosts := 0


func _init() -> void:
	y_sort_enabled = true
	floor_marks = _layer(-1, -DEPTH)
	floor_marks.max_sprites = MAX_SCUFFS
	under = _layer(-1, DEPTH)
	under_flat = _layer(-1, DEPTH)
	under_flat.use_silhouettes()
	over = _layer(5, 0.0)
	over_flat = _layer(6, 0.0)
	over_flat.use_silhouettes()
	glow = _layer(9, 0.0)
	var lit := CanvasItemMaterial.new()
	lit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = lit
	numbers = Node2D.new()
	numbers.z_index = 20
	add_child(numbers)


func _layer(z: int, y: float) -> Node2D:
	var l: Node2D = LAYER.new()
	l.z_index = z
	l.position.y = y
	add_child(l)
	return l


## Drops everything on screen; called whenever a room loads.
func clear() -> void:
	for l: Node2D in [floor_marks, under, under_flat, over, over_flat, glow]:
		l.clear()
	for n in numbers.get_children():
		numbers.remove_child(n)
		n.queue_free()


## Dash afterimage: a flat cyan or white copy of the sprite as it is right now.
func ghost(sprite: AnimatedSprite2D) -> void:
	under_flat.add_sprite(_frame_of(sprite), _pose_of(sprite), GHOSTS[_ghosts % GHOSTS.size()], 0.24, {"fade_from": 0.0})
	_ghosts += 1


## Small floor puff at the feet. dir is where the dust is thrown.
func dust(feet: Vector2, dir := Vector2.ZERO) -> void:
	under.add_sprite(DUST, _at(feet - Vector2(0, 12) + dir * 8.0, 0.0), Color.WHITE, 0.3, {"frames": 5})
	for i in 3:
		under.add_bit(feet, dir.rotated(randf_range(-0.7, 0.7)) * randf_range(50, 120) + Vector2(0, randf_range(-50, -10)), Color("d3bfa9"), randf_range(0.15, 0.28))


func muzzle(pos: Vector2, dir: Vector2, color: Color) -> void:
	over.add_sprite(MUZZLE, _at(pos, dir.angle()), color, 0.08, {"frames": 3, "rows": 2, "core": true, "origin": Vector2(3, 8)})
	for i in 3:
		over.add_bit(pos, dir.rotated(randf_range(-0.5, 0.5)) * randf_range(120, 260), color, randf_range(0.08, 0.16))
	# one spent casing, thrown back over the shoulder
	var side := -1.0 if dir.x >= 0.0 else 1.0
	over.add_bit(pos - dir * 18.0, Vector2(side * randf_range(60, 110), randf_range(-190, -140)), BRASS, 0.32, 1, 900.0)


## Crescent over the real melee reach. `pull` drags it back when a wall is close.
func slash(origin: Vector2, dir: Vector2, color: Color, flip: bool, pull := 0.0) -> void:
	var xf := Transform2D(dir.angle(), Vector2(PX, -PX if flip else PX), 0.0, origin - dir * pull)
	over.add_sprite(SLASH, xf, color, 0.16, {"frames": 4, "rows": 2, "core": true, "origin": Vector2(0, 24), "fade_from": 0.6})


## Directional spark fan; dir is where the sparks fly.
func impact(pos: Vector2, dir: Vector2, color: Color, big := false) -> void:
	over.add_sprite(SPARK, _at(pos, dir.angle()), color, 0.18 if big else 0.14, {"frames": 4, "rows": 2, "core": true, "origin": Vector2(1, 8)})
	for i in 7 if big else 4:
		over.add_bit(pos, dir.rotated(randf_range(-0.9, 0.9)) * randf_range(90, 260), color if i % 2 == 0 else color.lightened(0.5), randf_range(0.12, 0.26), 2 if big and i < 3 else 1)


## Pixels left along the path a bolt covered this frame.
func trail(from: Vector2, to: Vector2, color: Color) -> void:
	var steps := maxi(int(from.distance_to(to) / 8.0), 1)
	for i in steps:
		var c := color if i % 2 == 0 else color.darkened(0.25)
		over.add_bit(from.lerp(to, i / float(steps)), Vector2.ZERO, c, 0.1, 2)


## White flash, then a squash-pop of the last frame, a pixel burst and a floor mark.
func death(sprite: AnimatedSprite2D, feet: Vector2, tint: Color, big := false) -> void:
	var tex := _frame_of(sprite)
	var pose := _pose_of(sprite)
	over_flat.add_sprite(tex, pose, Color.WHITE, 0.07)
	# squashes toward the feet: the origin of the art moves to its bottom edge
	var h := tex.get_height()
	var foot := Transform2D(0.0, Vector2(signf(pose.determinant()) * PX, PX), 0.0, feet)
	over.add_sprite(tex, foot, Color.WHITE, 0.16, {"delay": 0.07, "origin": Vector2(tex.get_width() * 0.5, h), "end_scale": Vector2(1.7, 0.1), "fade_from": 0.7})
	var mid := feet - Vector2(0, h * PX * 0.4)
	for i in 26 if big else 12:
		var c: Color = [tint, tint.lightened(0.35), tint.darkened(0.35)][i % 3]
		over.add_bit(mid, Vector2.from_angle(randf() * TAU) * randf_range(60, 330 if big else 240) + Vector2(0, -70), c, randf_range(0.25, 0.5), 2 if i % 2 == 0 else 1, 420.0)
	scuff(feet - Vector2(0, 6), tint, 2 if big else 1)


## Something steps out of dark smoke.
func arrive(pos: Vector2) -> void:
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		dust(pos + Vector2(0, 24), dir)
	burst(pos, [Color("9f29c8"), Color("5f2d56"), Color("222222")] as Array[Color], 18, 200.0)


## Glowing pixels thrown out of a point. upward biases them into a fountain.
func burst(pos: Vector2, colors: Array[Color], count: int, speed: float, upward := 0.0, gravity := 260.0) -> void:
	for i in count:
		var vel := Vector2.from_angle(randf() * TAU) * randf_range(0.25, 1.0) * speed - Vector2(0, upward * randf_range(0.5, 1.0))
		glow.add_bit(pos, vel, colors[i % colors.size()], randf_range(0.3, 0.7), 2 if i % 3 == 0 else 1, gravity)


func scuff(pos: Vector2, tint: Color, size := 1) -> void:
	var dark := tint.darkened(0.72)
	dark.a = 0.6
	var xf := Transform2D(0.0, Vector2(PX, PX) * size, 0.0, pos.snapped(Vector2(PX, PX)))
	floor_marks.add_sprite(SCUFF, xf, dark, SCUFF_LIFE, {"frames": 3, "frame": randi() % 3, "fade_from": 0.55})


## Elastic pop, then drift up and fade. The font is rasterised at full size and only scaled to 1.
func number(pos: Vector2, text: String, color: Color, font_size: int) -> void:
	if numbers.get_child_count() >= MAX_NUMBERS:
		var oldest := numbers.get_child(0)
		numbers.remove_child(oldest)
		oldest.queue_free()
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("222222"))
	lbl.add_theme_constant_override("outline_size", 6)
	numbers.add_child(lbl)
	lbl.reset_size()
	lbl.pivot_offset = lbl.size * 0.5
	lbl.position = (pos - lbl.size * 0.5 + Vector2(randf_range(-12, 12), 0)).round()
	lbl.scale = Vector2(0.2, 0.2)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y - 32.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.3).set_delay(0.12)
	tw.tween_callback(lbl.queue_free)


func _at(pos: Vector2, angle: float) -> Transform2D:
	return Transform2D(angle, Vector2(PX, PX), 0.0, pos)


func _frame_of(sprite: AnimatedSprite2D) -> Texture2D:
	return sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)


func _pose_of(sprite: AnimatedSprite2D) -> Transform2D:
	var xf := sprite.global_transform * Transform2D(0.0, sprite.offset)
	return xf * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2.ZERO) if sprite.flip_h else xf
