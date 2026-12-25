@tool
extends Node2D
## One draw layer of short-lived effects. Everything is a row in an array drawn by this
## single node, so an effect can never outlive its layer or leak a node.
## Positions are given in world space, whatever the layer's own position.

const PX := Sprites.SCALE # one art pixel
const MAX_SPRITES := 96
const MAX_BITS := 420
const SILHOUETTE := "shader_type canvas_item;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() { COLOR = vec4(tint.rgb, tint.a * texture(TEXTURE, UV).a); }"

var max_sprites := MAX_SPRITES
var sprites: Array[Dictionary] = []
var bits: Array[Dictionary] = []


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Draws every sprite as a flat shape in its own colour (ghosts, death flash).
func use_silhouettes() -> void:
	var shader := Shader.new()
	shader.code = SILHOUETTE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = shader


## opts: frames (strip length, played over life), rows, core (draw row 1 untinted on top), frame (fixed),
## delay, fade_from (share of life after which alpha drops), end_scale, origin (art px, default centre).
func add_sprite(tex: Texture2D, xf: Transform2D, color: Color, life: float, opts := {}) -> void:
	if sprites.size() >= max_sprites:
		sprites.pop_front() # oldest first
	var s := {"tex": tex, "xf": xf, "color": color, "life": life, "age": 0.0, "frames": 1, "rows": 1, "core": false,
		"frame": -1, "delay": 0.0, "fade_from": 1.0, "end_scale": Vector2.ONE}
	s.merge(opts, true)
	s.age = -float(s.delay)
	sprites.append(s)


## A square pixel particle, size in art pixels.
func add_bit(pos: Vector2, vel: Vector2, color: Color, life: float, size := 1, gravity := 0.0) -> void:
	if bits.size() >= MAX_BITS:
		bits.pop_front()
	bits.append({"pos": pos, "vel": vel, "color": color, "life": life, "age": 0.0, "size": size, "gravity": gravity})


func clear() -> void:
	sprites.clear()
	bits.clear()
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if sprites.is_empty() and bits.is_empty():
		return
	for s in sprites:
		s.age += delta
	for b in bits:
		b.age += delta
		b.vel = (b.vel as Vector2) * maxf(1.0 - 5.0 * delta, 0.0) + Vector2(0, b.gravity * delta)
		b.pos += b.vel * delta
	sprites = sprites.filter(_alive)
	bits = bits.filter(_alive)
	queue_redraw()


func _alive(e: Dictionary) -> bool:
	return e.age < e.life


func _draw() -> void:
	var to_local := Transform2D(0.0, -position)
	for s in sprites:
		if s.age < 0.0:
			continue
		var t: float = s.age / s.life
		var tex: Texture2D = s.tex
		var size := Vector2(tex.get_width() / float(s.frames), tex.get_height() / float(s.rows))
		var frame: int = s.frame if s.frame >= 0 else mini(int(t * s.frames), s.frames - 1)
		var color: Color = s.color
		if t > s.fade_from:
			color.a *= (1.0 - t) / (1.0 - s.fade_from)
		var origin: Vector2 = s.get("origin", size * 0.5)
		draw_set_transform_matrix(to_local * (s.xf as Transform2D) * Transform2D(0.0, Vector2.ONE.lerp(s.end_scale, t), 0.0, Vector2.ZERO))
		var at := Rect2(-origin, size)
		draw_texture_rect_region(tex, at, Rect2(Vector2(frame * size.x, 0), size), color)
		if s.core:
			draw_texture_rect_region(tex, at, Rect2(Vector2(frame * size.x, size.y), size), Color(1, 1, 1, color.a))
	draw_set_transform_matrix(to_local)
	for b in bits:
		var px: float = b.size * PX
		if b.size > 1 and b.age > b.life * 0.55:
			px = PX # shrinks by whole pixels instead of fading to mush
		draw_rect(Rect2((b.pos - Vector2(px, px) * 0.5).snapped(Vector2(PX, PX)), Vector2(px, px)), b.color)
