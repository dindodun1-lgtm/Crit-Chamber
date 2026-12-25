extends StaticBody2D
## One solid piece of a layout: collider on its rect, drawn with 0x72 art at 3x.

var rect := Rect2()
var kind := "wall"
var tint := Color.WHITE

var _tex: Texture2D


func _ready() -> void:
	position = rect.get_center()
	var cs := CollisionShape2D.new()
	var shp := RectangleShape2D.new()
	shp.size = rect.size
	cs.shape = shp
	add_child(cs)
	if kind == "prop":
		return # collider only: room_set.gd draws the art
	var file: String = {"wall": "wall_mid", "column": "column", "crate": "crate"}[kind]
	_tex = load(Sprites.DIR + file + ".png")
	if kind != "crate":
		modulate = tint
	if kind == "wall":
		z_index = -1 # flat: entities draw over it


func _draw() -> void:
	if _tex == null:
		return
	var top_left := -rect.size * 0.5
	var cell := 16.0 * Sprites.SCALE
	if kind == "wall":
		for r in int(ceil(rect.size.y / cell)):
			for c in int(ceil(rect.size.x / cell)):
				var off := Vector2(c, r) * cell
				var size := (rect.size - off).min(Vector2(cell, cell))
				draw_texture_rect_region(_tex, Rect2(top_left + off, size), Rect2(Vector2.ZERO, size / Sprites.SCALE))
		draw_rect(Rect2(top_left, Vector2(rect.size.x, 8)), Color(0.45, 0.4, 0.47))
		draw_rect(Rect2(top_left + Vector2(0, rect.size.y - 6), Vector2(rect.size.x, 6)), Color(0.07, 0.05, 0.08))
		return
	# tall sprites stand on their cell and overlap the floor above it
	var art := _tex.get_size() * Sprites.SCALE
	for r in int(rect.size.y / cell):
		for c in int(rect.size.x / cell):
			var base := top_left + Vector2(c, r + 1) * cell
			draw_texture_rect(_tex, Rect2(base - Vector2(0, art.y), art), false)
