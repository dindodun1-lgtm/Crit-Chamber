extends RefCounted
## Small builders for popups. Looks come from assets/ui/dungeon_theme.tres; all text wraps.

const GOLD := Color(0.95, 0.8, 0.45)
const DIM := Color(0.66, 0.64, 0.6)
const VOID := Color(0.025, 0.022, 0.035) # clear colour; never the default grey


static func label(text: String, size := 18, width := 0.0, color := Color(0.93, 0.91, 0.86), centered := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func button(text: String, action: Callable, width := 520.0) -> Button:
	var b := Button.new()
	b.text = text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(width, 52)
	b.focus_mode = Control.FOCUS_NONE # Space is dash, not "press button"
	b.pressed.connect(action)
	return b


## A themed panel centred in `parent`; returns the column to fill.
static func popup(parent: Control, left_anchor := 0.0, separation := 12) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.anchor_left = left_anchor
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	panel.add_child(box)
	return box


static func clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
