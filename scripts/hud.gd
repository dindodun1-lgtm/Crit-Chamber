extends CanvasLayer

@onready var deck = get_node("../DeckManager")
@onready var player = get_node("../Player")
const WEAPON_WIDGET := preload("res://scripts/weapon_widget.gd")

@onready var info: Label = $Info
@onready var game_over: Control = $GameOver

var _over := false
var _weapons: VBoxContainer
var _info_bg := ColorRect.new()


func _ready() -> void:
	_weapons = WEAPON_WIDGET.new()
	add_child(_weapons)
	_weapons.setup(deck)
	move_child(_weapons, 0)
	_info_bg.color = Color(0.03, 0.03, 0.05, 0.8)
	add_child(_info_bg)
	move_child(_info_bg, info.get_index())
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
	var map: Control = get_parent().get("_map_screen")
	_weapons.visible = map == null or not map.visible
	_weapons.refresh()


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
