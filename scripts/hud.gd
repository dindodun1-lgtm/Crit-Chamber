extends CanvasLayer

@onready var deck = get_node("../DeckManager")
@onready var player = get_node("../Player")
@onready var slots: HBoxContainer = $Slots
@onready var info: Label = $Info
@onready var game_over: Control = $GameOver

var _over := false
var _slot_styles: Array[StyleBoxFlat] = []
var _info_bg := ColorRect.new()


func _ready() -> void:
	for i in 3:
		var panel: PanelContainer = slots.get_child(i)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.08, 0.1, 0.9)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(8)
		panel.add_theme_stylebox_override("panel", sb)
		_slot_styles.append(sb)
	_info_bg.color = Color(0.03, 0.03, 0.05, 0.8)
	add_child(_info_bg)
	move_child(_info_bg, info.get_index())
	deck.changed.connect(refresh)
	player.died.connect(_on_player_died)
	game_over.visible = false
	refresh()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var names: Array = []
	for c in player.charms:
		names.append(c.charm_name)
	var room: int = get_parent().get("current_room")
	var gold: int = get_parent().get("gold")
	info.text = "Room %d    Gold: %d\nHP: %d/%d\nCharms: %s" % [room, gold, player.hp, player.max_hp, ", ".join(names)]
	_info_bg.position = info.position - Vector2(8, 6)
	_info_bg.size = info.get_minimum_size() + Vector2(16, 12)
	for i in 3:
		var panel: PanelContainer = slots.get_child(i)
		var label: Label = panel.get_child(0)
		var card: WeaponCard = deck.hand[i]
		var col := Color(0.6, 0.6, 0.6)
		if card:
			col = WeaponCard.color_for(card.damage_type)
			var type_name: String = WeaponCard.DamageType.keys()[card.damage_type].capitalize()
			var status := "Charges: %d/%d" % [deck.charges[i], card.max_charges]
			if deck.reload_left[i] > 0.0:
				status = "Reloading..."
			elif deck.charges[i] == 0:
				status = "RELOAD"
			label.text = "[%d] %s\n%s\n%s" % [i + 1, card.card_name, type_name, status]
		else:
			label.text = "[%d] (empty)" % (i + 1)
		var active: bool = i == deck.active_slot
		# inactive slots: bright text, dimmed border/fill (readable without competing with the active slot)
		label.add_theme_color_override("font_color", col if active else Color(0.95, 0.95, 0.98))
		_slot_styles[i].border_color = col if active else col.darkened(0.25)
		_slot_styles[i].bg_color = Color(0.14, 0.14, 0.18, 0.95) if active else Color(0.09, 0.09, 0.12, 0.9)


func _on_player_died() -> void:
	_show_overlay()
	_over = true


## Act Cleared. Input waits a moment so clicks from the boss fight don't skip it.
func show_end(text: String) -> void:
	game_over.get_node("Label").text = text
	_show_overlay()
	await get_tree().create_timer(1.0, true, false, true).timeout
	_over = true


func _show_overlay() -> void:
	get_viewport().gui_release_focus()
	game_over.mouse_filter = Control.MOUSE_FILTER_IGNORE # let clicks reach _unhandled_input
	game_over.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not _over:
		return
	var enter := false
	var click := false
	if event is InputEventKey:
		var key := event as InputEventKey
		enter = key.pressed and not key.echo and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER)
	elif event is InputEventMouseButton:
		click = (event as InputEventMouseButton).pressed
	if enter or click:
		get_tree().reload_current_scene()
