extends VBoxContainer
## Compact bottom-left loadout: one small card per weapon slot.

const UI := preload("res://scripts/ui.gd")

var _deck: Node
var _cards: Array[Dictionary] = []


func setup(deck: Node) -> void:
	_deck = deck
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	position = Vector2.ZERO
	offset_left = 16
	offset_right = 316
	offset_bottom = -16
	offset_top = -16
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in deck.SLOTS:
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(8)
		sb.set_border_width_all(2)
		panel.add_theme_stylebox_override("panel", sb)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		panel.add_child(col)
		var top := HBoxContainer.new()
		col.add_child(top)
		var badge := Label.new()
		badge.add_theme_font_size_override("font_size", 12)
		badge.add_theme_color_override("font_color", Color(0.04, 0.04, 0.06))
		var badge_box := StyleBoxFlat.new()
		badge_box.set_corner_radius_all(4)
		badge_box.content_margin_left = 6
		badge_box.content_margin_right = 6
		badge.add_theme_stylebox_override("normal", badge_box)
		var title := Label.new()
		title.add_theme_font_size_override("font_size", 16)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.clip_text = true
		top.add_child(title)
		top.add_child(badge)
		var level := Label.new()
		level.add_theme_font_size_override("font_size", 13)
		level.add_theme_color_override("font_color", UI.GOLD)
		col.add_child(level)
		var state := Label.new()
		state.add_theme_font_size_override("font_size", 14)
		col.add_child(state)
		add_child(panel)
		_cards.append({"box": sb, "badge": badge, "badge_box": badge_box, "title": title, "level": level, "state": state})
	refresh()


func refresh() -> void:
	for i in _cards.size():
		var c := _cards[i]
		var card: WeaponCard = _deck.hand[i]
		var col := WeaponCard.color_for(card.damage_type)
		var active: bool = i == _deck.active_slot
		c.title.text = "[%d] %s" % [i + 1, card.card_name]
		c.title.modulate.a = 1.0 if active else 0.7
		c.badge.text = WeaponCard.DamageType.keys()[card.damage_type]
		c.badge_box.bg_color = col
		c.level.text = card.level_text()
		c.level.visible = c.level.text != ""
		if _deck.reload_left[i] > 0.0:
			c.state.text = "Reloading..."
		elif _deck.charges[i] == 0:
			c.state.text = "RELOAD  [R]"
		else:
			c.state.text = "%s%s  %d/%d" % ["◆".repeat(_deck.charges[i]), "◇".repeat(card.max_charges - _deck.charges[i]), _deck.charges[i], card.max_charges]
		c.state.add_theme_color_override("font_color", UI.GOLD if _deck.charges[i] == 0 else (col.lightened(0.2) if active else UI.DIM))
		c.box.bg_color = Color(0.11, 0.11, 0.155, 0.95) if active else Color(0.055, 0.055, 0.08, 0.85)
		c.box.border_color = col if active else col.darkened(0.6)
