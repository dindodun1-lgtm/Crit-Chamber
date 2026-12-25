extends CanvasLayer

@onready var deck = get_node("../DeckManager")
@onready var player = get_node("../Player")
@onready var slots: HBoxContainer = $Slots
@onready var info: Label = $Info
@onready var game_over: Control = $GameOver

var _over := false
var _slot_styles: Array[StyleBoxFlat] = []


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
	info.text = "Room %d\nHP: %d/%d\nCharms: %s" % [room, player.hp, player.max_hp, ", ".join(names)]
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
		label.add_theme_color_override("font_color", col)
		_slot_styles[i].border_color = col
		panel.modulate = Color.WHITE if i == deck.active_slot else Color(0.45, 0.45, 0.45)


func _on_player_died() -> void:
	_over = true
	get_viewport().gui_release_focus()
	game_over.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not _over:
		return
	var enter: bool = event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER)
	var click: bool = event is InputEventMouseButton and event.pressed
	if enter or click:
		get_tree().reload_current_scene()
