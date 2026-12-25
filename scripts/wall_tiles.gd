class_name WallTiles
extends Node2D

## Tiles a 0x72 wall texture across a rect (centred on the node), 3x nearest-filtered.
## Top/bottom walls use the horizontal mid tile; side walls use the vertical one.
var rect_size := Vector2.ZERO
var inward := Vector2.ZERO # direction from this wall toward the arena centre

var _tex_h: Texture2D
var _tex_v: Texture2D


func _ready() -> void:
	_tex_h = load(Sprites.DIR + "wall_mid.png")
	_tex_v = load(Sprites.DIR + "wall_left.png")


func _draw() -> void:
	var cell := 16.0 * Sprites.SCALE
	var horizontal := rect_size.x >= rect_size.y
	var tex: Texture2D = _tex_h if horizontal else _tex_v
	var origin := -rect_size * 0.5
	var cols := int(ceil(rect_size.x / cell))
	var rows := int(ceil(rect_size.y / cell))
	for r in rows:
		for c in cols:
			var pos := origin + Vector2(c, r) * cell
			var size := Vector2(minf(cell, rect_size.x - c * cell), minf(cell, rect_size.y - r * cell))
			# clip the texture to the remaining span so the wall never overhangs its collider
			draw_texture_rect_region(tex, Rect2(pos, size), Rect2(Vector2.ZERO, size / Sprites.SCALE))
	# lit inner edge (on the side facing the arena centre) so the boundary reads against the floor
	var rim := Color(0.32, 0.3, 0.36, 0.9)
	if horizontal:
		var y := rect_size.y * 0.5 - 4.0 if inward.y < 0.0 else -rect_size.y * 0.5
		draw_rect(Rect2(-rect_size.x * 0.5, y, rect_size.x, 4.0), rim)
	else:
		var x := rect_size.x * 0.5 - 4.0 if inward.x < 0.0 else -rect_size.x * 0.5
		draw_rect(Rect2(x, -rect_size.y * 0.5, 4.0, rect_size.y), rim)
