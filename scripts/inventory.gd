extends ColorRect
## Tab / I pause sheet: both weapons and every charm in full.

const UI := preload("res://scripts/ui.gd")

var _main: Node
var _box: VBoxContainer


func setup(main: Node) -> void:
	_main = main
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(0, 0, 0, 0.72)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = UI.popup(self, 0.0, 10)
	visible = false


## _input, not _unhandled_input: Tab would otherwise move GUI focus first.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	if not _main.can_pause():
		return
	_build()
	visible = true
	get_tree().paused = true


func close() -> void:
	visible = false
	get_tree().paused = false


func _build() -> void:
	UI.clear(_box)
	_box.add_child(UI.label("INVENTORY", 26, 720, UI.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_box.add_child(row)
	for i in _main.deck.hand.size():
		row.add_child(_weapon_card(i))
	var charms: Array = _main.player.charms
	_box.add_child(UI.label("Charms %d/%d" % [charms.size(), Charm.MAX], 18, 720, UI.GOLD))
	var slots := HBoxContainer.new()
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	slots.add_theme_constant_override("separation", 8)
	_box.add_child(slots)
	for i in Charm.MAX:
		slots.add_child(_charm_slot(charms[i].charm_name if i < charms.size() else ""))
	var status := "All %d slots full: no more Charms can be taken." if charms.size() >= Charm.MAX else "Applied left to right. %d slots at most."
	_box.add_child(UI.label(status % Charm.MAX, 13, 720, UI.DIM))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 180)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(scroll)
	var list := GridContainer.new()
	list.columns = 2
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", 16)
	list.add_theme_constant_override("v_separation", 10)
	scroll.add_child(list)
	for i in charms.size():
		var c: Charm = charms[i]
		var entry := VBoxContainer.new()
		entry.add_child(UI.label("%d. %s" % [i + 1, c.charm_name], 17, 336, UI.GOLD, false))
		entry.add_child(UI.label(c.description, 15, 336, UI.DIM, false))
		list.add_child(entry)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	_box.add_child(buttons)
	buttons.add_child(UI.button("Resume", close, 240))
	buttons.add_child(UI.button("Main Menu", _main.to_menu, 240))


## One of the five slot boxes; an empty name is an empty slot.
func _charm_slot(charm_name: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(137, 34)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.13, 0.2) if charm_name != "" else Color(0, 0, 0, 0)
	sb.border_color = UI.GOLD if charm_name != "" else Color(UI.DIM, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", sb)
	var label := Label.new()
	label.text = charm_name if charm_name != "" else "empty"
	label.add_theme_font_size_override("font_size", 13)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if charm_name == "":
		label.add_theme_color_override("font_color", UI.DIM)
	panel.add_child(label)
	return panel


func _weapon_card(slot: int) -> PanelContainer:
	var w: WeaponCard = _main.deck.hand[slot]
	var col := WeaponCard.color_for(w.damage_type)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.09, 0.125)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(UI.label("Slot %d: %s" % [slot + 1, w.card_name], 18, 332))
	box.add_child(UI.label(WeaponCard.DamageType.keys()[w.damage_type], 15, 332, col))
	box.add_child(UI.label("Upgrades: %s" % (w.level_text() if w.level_text() != "" else "none"), 14, 332, UI.GOLD))
	var style: String = WeaponCard.AttackStyle.keys()[w.attack_style].capitalize()
	box.add_child(UI.label("%d damage  ·  %d/%d charges\n%.1f shots per second  ·  %s" % [w.base_damage, _main.deck.charges[slot], w.max_charges, w.fire_rate, style], 14, 332, UI.DIM))
	return panel
