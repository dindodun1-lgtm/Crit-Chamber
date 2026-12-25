extends Control
## Route picker: draws the links and one button per node; only reachable nodes are enabled.

signal picked(index: int)

const RUN_MAP := preload("res://scripts/run_map.gd")
const BUTTON := Vector2(104, 48)

var _map: Array = []
var _path: Array[int] = [] # chosen node index per visited column
var _buttons: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)


func open(map: Array, path: Array[int]) -> void:
	_map = map
	_path = path
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_buttons.clear()
	var next_col := path.size()
	var open_nodes: Array = []
	if next_col == 0:
		open_nodes = range(map[0].size())
	elif next_col < map.size():
		open_nodes = map[next_col - 1][path[-1]].next
	for c in map.size():
		var col: Array = []
		for i in map[c].size():
			var b := Button.new()
			b.text = RUN_MAP.NAMES[map[c][i].type]
			b.size = BUTTON
			b.focus_mode = Control.FOCUS_NONE # Space is dash, not "press button"
			b.disabled = not (c == next_col and open_nodes.has(i))
			if c < path.size() and path[c] == i:
				b.add_theme_color_override("font_disabled_color", Color(1.0, 0.85, 0.2))
			b.pressed.connect(picked.emit.bind(i))
			for state: String in ["normal", "hover", "pressed", "disabled"]:
				var sb := StyleBoxFlat.new()
				sb.bg_color = Color(0.3, 0.3, 0.4) if state == "hover" else Color(0.2, 0.2, 0.27) if state != "disabled" else Color(0.09, 0.09, 0.12)
				sb.set_corner_radius_all(6)
				b.add_theme_stylebox_override(state, sb)
			add_child(b)
			col.append(b)
		_buttons.append(col)
	visible = true
	_layout()


func _center(c: int, i: int) -> Vector2:
	var x := lerpf(0.1, 0.9, float(c) / (_map.size() - 1)) * size.x
	var y: float = (0.2 + 0.55 * (i + 0.5) / _map[c].size()) * size.y
	return Vector2(x, y)


func _layout() -> void:
	for c in _buttons.size():
		for i in _buttons[c].size():
			_buttons[c][i].position = _center(c, i) - BUTTON * 0.5
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.04, 0.85))
	for c in _map.size() - 1:
		for i in _map[c].size():
			for j: int in _map[c][i].next:
				var walked: bool = c + 1 < _path.size() and _path[c] == i and _path[c + 1] == j
				draw_line(_center(c, i), _center(c + 1, j), Color(1.0, 0.85, 0.2) if walked else Color(0.55, 0.55, 0.65), 3.0)
