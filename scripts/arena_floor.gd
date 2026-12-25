extends Node2D

## 0x72 stone floor: 16px tiles drawn at 3x (48px cells), varied per cell by a fixed hash.
const HALF := Vector2(640, 460)
const MARGIN := 80.0
const CELL := 16.0 * Sprites.SCALE
const BACKDROP := Vector2(2400, 1600) # rock beyond the walls, so no window shape shows a void

var _tiles: Array[Texture2D] = []
var _tint := Color.WHITE
var _rock_tint := Color.WHITE
var _rock: Texture2D
var _seed := 0 # shifts the pattern, so rooms of one theme differ


func _ready() -> void:
	z_index = -2
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_rock = load(Sprites.DIR + "wall_mid.png")


func setup(theme: Dictionary, pattern: int) -> void:
	_tint = theme.floor_tint
	_rock_tint = (theme.wall_tint as Color) * 0.3
	_rock_tint.a = 1.0
	_seed = pattern
	_tiles.clear()
	for i: int in theme.floor_tiles:
		_tiles.append(load(Sprites.DIR + "floor_%d.png" % i))
	queue_redraw()


func _draw() -> void:
	if _tiles.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(Sprites.SCALE, Sprites.SCALE))
	draw_texture_rect(_rock, Rect2(-BACKDROP / Sprites.SCALE, BACKDROP * 2.0 / Sprites.SCALE), true, _rock_tint)
	draw_set_transform(Vector2.ZERO)
	var ext := HALF + Vector2(MARGIN, MARGIN)
	var origin := -ext
	var cols := int(ceil(ext.x * 2.0 / CELL))
	var rows := int(ceil(ext.y * 2.0 / CELL))
	for r in rows:
		for c in cols:
			var h := _hash(c + _seed, r)
			var idx := int(h * _tiles.size()) % _tiles.size()
			# checker plus per-tile jitter, so individual slabs read clearly
			var v := (1.08 if (r + c) % 2 == 0 else 0.86) + (_hash(c + 57 + _seed, r + 31) - 0.5) * 0.16
			draw_texture_rect(_tiles[idx], Rect2(origin + Vector2(c, r) * CELL, Vector2(CELL, CELL)), false, Color(_tint.r * v, _tint.g * v, _tint.b * v))


func _hash(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n % 1000) / 1000.0
