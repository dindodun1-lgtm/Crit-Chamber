extends Node2D

## Procedural stone-grid floor. Deterministic (hash-based) so it never shimmers.
const HALF := Vector2(640, 460)
const TILE := 80.0
const MARGIN := 80.0


func _draw() -> void:
	var cols := int(ceil((HALF.x + MARGIN) * 2.0 / TILE))
	var rows := int(ceil((HALF.y + MARGIN) * 2.0 / TILE))
	var origin := Vector2(-HALF.x - MARGIN, -HALF.y - MARGIN)
	draw_rect(Rect2(origin, Vector2(cols, rows) * TILE), Color(0.07, 0.07, 0.09))
	for r in rows:
		for c in cols:
			var p := origin + Vector2(c, r) * TILE
			var h := _hash(c, r)
			var base := Color(0.17, 0.165, 0.19).lerp(Color(0.13, 0.125, 0.145), h)
			var inner := Rect2(p + Vector2(3, 3), Vector2(TILE - 6, TILE - 6))
			draw_rect(inner, base)
			# bevel highlight (top/left) and shadow (bottom/right)
			draw_line(p + Vector2(3, 3), p + Vector2(TILE - 3, 3), base.lightened(0.12), 2.0)
			draw_line(p + Vector2(3, 3), p + Vector2(3, TILE - 3), base.lightened(0.08), 2.0)
			draw_line(p + Vector2(3, TILE - 3), p + Vector2(TILE - 3, TILE - 3), base.darkened(0.35), 2.0)
			draw_line(p + Vector2(TILE - 3, 3), p + Vector2(TILE - 3, TILE - 3), base.darkened(0.3), 2.0)
			# occasional crack
			if h > 0.7:
				var a := p + Vector2(TILE * 0.3, TILE * 0.4)
				draw_line(a, a + Vector2(TILE * 0.2, TILE * 0.15), base.darkened(0.45), 1.5)


func _hash(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n % 1000) / 1000.0
