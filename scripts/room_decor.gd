extends Node2D
## Theme art hung on every wall that faces the floor below it. New random picks per room.

const CELL := 16.0 * Sprites.SCALE
const SPACING := 4 # wall cells per decoration
const DRAW_LAST := 2000.0 # y-sorted parent: a large y draws over the walls at the same z

var _items: Array[Dictionary] = []


func _ready() -> void:
	z_index = -1
	position.y = DRAW_LAST


## faces: x/end.x is the wall's span, end.y its bottom edge.
func setup(theme: Dictionary, faces: Array[Rect2], solids: Array[Rect2]) -> void:
	_items.clear()
	for f in faces:
		var cells := int(f.size.x / CELL)
		for start in range(0, cells, SPACING):
			var c := start + randi() % SPACING
			if c >= cells:
				continue
			var pos := Vector2(f.position.x + c * CELL, f.end.y)
			# skip spots buried behind another solid
			if solids.any(func(r: Rect2) -> bool: return r.intersects(Rect2(pos + Vector2(1, 1), Vector2(CELL - 2.0, CELL)))):
				continue
			var face: Dictionary = theme.faces.pick_random()
			_items.append({"tex": load(Sprites.DIR + face.tex + ".png"), "pos": pos - Vector2(0, CELL), "tint": theme.wall_tint})
			if face.has("base"):
				_items.append({"tex": load(Sprites.DIR + face.base + ".png"), "pos": pos, "tint": theme.floor_tint})
	queue_redraw()


func _draw() -> void:
	for i in _items:
		var pos: Vector2 = i.pos - Vector2(0, DRAW_LAST)
		draw_texture_rect(i.tex, Rect2(pos, Vector2(CELL, CELL)), false, i.tint)
