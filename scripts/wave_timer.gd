extends PanelContainer
## Top-centre countdown to the next enemy wave; hidden when none is coming.

const UI := preload("res://scripts/ui.gd")

var label := Label.new()
var _main: Node


func setup(main: Node) -> void:
	_main = main
	anchor_left = 0.5
	anchor_right = 0.5
	grow_horizontal = Control.GROW_DIRECTION_BOTH # stays centred as the text changes
	offset_left = 0
	offset_right = 0
	offset_top = 12
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", UI.GOLD)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	visible = false


func refresh() -> void:
	visible = _main.wave_pending()
	if visible:
		label.text = "Wave %d/%d in %ds" % [_main.waves_spawned + 1, _main.waves_total, ceili(_main.wave_time_left)]
