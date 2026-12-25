extends Node2D

## 0x72 stone floor: 16px tiles drawn at 3x (48px cells), varied per cell by a fixed hash.
const HALF := Vector2(640, 460)
const MARGIN := 80.0
const CELL := 16.0 * Sprites.SCALE

var _tiles: Array[Texture2D] = []


func _ready() -> void:
	z_index = -2
	for i in range(1, 9):
		_tiles.append(load(Sprites.DIR + "floor_%d.png" % i))


func _draw() -> void:
	var ext := HALF + Vector2(MARGIN, MARGIN)
	var origin := -ext
	var cols := int(ceil(ext.x * 2.0 / CELL))
	var rows := int(ceil(ext.y * 2.0 / CELL))
	for r in rows:
		for c in cols:
			var h := _hash(c, r)
			var idx := int(h * _tiles.size()) % _tiles.size()
			draw_texture_rect(_tiles[idx], Rect2(origin + Vector2(c, r) * CELL, Vector2(CELL, CELL)), false)


func _hash(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n % 1000) / 1000.0
