extends PanelContainer
## Top-left run status: act and room, HP, gold, charm chips.

const UI := preload("res://scripts/ui.gd")
const WIDTH := 340.0

var _main: Node
var _where: Label
var _gold: Label
var _hp: ProgressBar
var _hp_text: Label
var _chips: HFlowContainer
var _hint: Label
var _shown: Array = []
var _chip_tweens: Dictionary = {} # slot -> Tween

const CHIP := Color(0.16, 0.13, 0.2)
const CHIP_TEXT := Color(0.93, 0.91, 0.86)
const CHIP_STEP := 0.055 # seconds between chips, so the chain reads left to right


func setup(main: Node) -> void:
	_main = main
	position = Vector2(14, 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.045, 0.065, 0.9)
	sb.border_color = Color(0.62, 0.5, 0.28, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = WIDTH
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	_where = Label.new()
	_where.add_theme_font_size_override("font_size", 17)
	_where.add_theme_color_override("font_color", UI.GOLD)
	_where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_where)
	_gold = Label.new()
	_gold.add_theme_font_size_override("font_size", 17)
	top.add_child(_gold)
	_hp = ProgressBar.new()
	_hp.show_percentage = false
	_hp.custom_minimum_size = Vector2(WIDTH, 20)
	_hp.add_theme_stylebox_override("background", _box(Color(0.14, 0.07, 0.09)))
	_hp.add_theme_stylebox_override("fill", _box(Color(0.66, 0.12, 0.17)))
	col.add_child(_hp)
	_hp_text = Label.new()
	_hp_text.add_theme_font_size_override("font_size", 13)
	_hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp.add_child(_hp_text)
	_chips = HFlowContainer.new()
	_chips.custom_minimum_size.x = WIDTH
	col.add_child(_chips)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 13)
	col.add_child(_hint)
	refresh()


func refresh() -> void:
	var player: Node = _main.player
	_where.text = "ACT %d  ·  ROOM %d" % [_main.act, _main.current_room]
	_gold.text = "Gold %d" % _main.gold
	_hp.max_value = player.max_hp
	_hp.value = player.hp
	_hp_text.text = "HP %d / %d" % [player.hp, player.max_hp]
	var held: int = player.charms.size()
	var full := held >= Charm.MAX
	_hint.text = "Charms %d/%d%s  ·  [Tab] details" % [held, Charm.MAX, " (FULL)" if full else ""]
	_hint.add_theme_color_override("font_color", UI.GOLD if full else UI.DIM)
	var names: Array = player.charms.map(func(c: Charm) -> String: return c.charm_name)
	if names == _shown:
		return
	_shown = names
	UI.clear(_chips)
	_chip_tweens.clear()
	for n: String in names:
		var chip := Label.new()
		chip.text = n
		chip.add_theme_font_size_override("font_size", 12)
		chip.add_theme_color_override("font_color", CHIP_TEXT)
		var sb := _box(CHIP)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		chip.add_theme_stylebox_override("normal", sb)
		_chips.add_child(chip)


## Bounces and lights the given slots one after another. A chip already mid-bounce
## finishes first, so rapid fire keeps the whole chain rolling instead of restarting it.
func pulse(slots: Array[int]) -> void:
	for rank in slots.size():
		var slot := slots[rank]
		if slot >= _chips.get_child_count():
			continue
		var running: Tween = _chip_tweens.get(slot)
		if running != null and running.is_running():
			continue
		var chip: Label = _chips.get_child(slot)
		var sb: StyleBoxFlat = chip.get_theme_stylebox("normal")
		chip.pivot_offset = chip.size * 0.5
		var tw := chip.create_tween()
		_chip_tweens[slot] = tw
		tw.tween_interval(maxf(rank * CHIP_STEP, 0.001))
		tw.tween_property(chip, "scale", Vector2(1.28, 1.28), 0.05).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(sb, "bg_color", UI.GOLD, 0.04)
		tw.parallel().tween_property(chip, "theme_override_colors/font_color", CHIP, 0.04)
		tw.tween_property(chip, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(sb, "bg_color", CHIP, 0.22)
		tw.parallel().tween_property(chip, "theme_override_colors/font_color", CHIP_TEXT, 0.12)


func _box(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(8)
	return sb
