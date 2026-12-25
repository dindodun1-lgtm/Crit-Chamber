@tool
extends RefCounted
## Static room designs. Rects are world pixels; the arena is 1280x920 centred on the origin.
## Keep every gap between solids (and to the outer walls) either 0 or at least 96px.

const HALF := Vector2(640, 460)


static func _wall(x: float, y: float, w: float, h: float) -> Dictionary:
	return {"rect": Rect2(x, y, w, h), "kind": "wall"}


static func _column(x: float, y: float) -> Dictionary:
	return {"rect": Rect2(x - 24.0, y - 24.0, 48, 48), "kind": "column"}


static func _crate(x: float, y: float, w := 48.0, h := 48.0) -> Dictionary:
	return {"rect": Rect2(x, y, w, h), "kind": "crate"}


## Thick rock filling the border, leaving an 800x580 room.
static func _cell_walls() -> Array:
	return [_wall(-640, -460, 240, 920), _wall(400, -460, 240, 920), _wall(-400, -460, 800, 170), _wall(-400, 290, 800, 170)]


static func all() -> Array[Dictionary]:
	var ring: Array = []
	for p: Vector2 in [Vector2(-360, -200), Vector2(-120, -70), Vector2(120, -200), Vector2(360, -70), Vector2(-360, 120), Vector2(-120, 250), Vector2(120, 120), Vector2(360, 250)]:
		ring.append(_column(p.x, p.y))
	var colonnade: Array = []
	for x in [-320, 0, 320]:
		for y in [-170, 170]:
			colonnade.append(_column(x, y))
	return [
		{"name": "Clear hall", "kind": "open", "spawn": Vector2(-480, 0), "solids": []},
		{"name": "Storeroom", "kind": "open", "spawn": Vector2(-480, 0), "solids": [
			_crate(-640, -460, 96), _crate(-640, -412), _crate(544, -460, 96), _crate(592, -412),
			_crate(-640, 412, 96), _crate(-640, 364), _crate(544, 412, 96), _crate(592, 364),
		]},
		{"name": "Colonnade", "kind": "pillars", "spawn": Vector2(-480, 0), "solids": colonnade},
		{"name": "Pillar field", "kind": "pillars", "spawn": Vector2(-500, 0), "solids": ring},
		{"name": "Great block", "kind": "center", "spawn": Vector2(-480, 0), "solids": [_wall(-160, -110, 320, 220)]},
		{"name": "Cross", "kind": "center", "spawn": Vector2(-480, 0), "solids": [_wall(-48, -220, 96, 440), _wall(-220, -48, 440, 96)]},
		{"name": "Gatehouse", "kind": "split", "spawn": Vector2(-480, 0), "solids": [_wall(-96, -460, 192, 360), _wall(-96, 100, 192, 360)]},
		{"name": "Galleries", "kind": "split", "spawn": Vector2(-400, 300), "solids": [_wall(-640, -72, 520, 144), _wall(120, -72, 520, 144)]},
		{"name": "Cell", "kind": "cramped", "spawn": Vector2(-320, 0), "solids": _cell_walls()},
		{"name": "Vault", "kind": "cramped", "spawn": Vector2(-320, 0), "solids": _cell_walls() + [_column(-130, 0), _column(130, 0)]},
	]
