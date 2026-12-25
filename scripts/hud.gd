extends CanvasLayer

@onready var deck = get_node("../DeckManager")
@onready var player = get_node("../Player")
const WEAPON_WIDGET := preload("res://scripts/weapon_widget.gd")
const STATUS_BAR := preload("res://scripts/status_bar.gd")
const INVENTORY := preload("res://scripts/inventory.gd")
const WAVE_TIMER := preload("res://scripts/wave_timer.gd")
const END_SCREEN := preload("res://scripts/end_screen.gd")

var _weapons: VBoxContainer
var _status: PanelContainer
var inventory: ColorRect
var end_screen: ColorRect
var wave_timer: PanelContainer


func _ready() -> void:
	_weapons = WEAPON_WIDGET.new()
	add_child(_weapons)
	_weapons.setup(deck)
	move_child(_weapons, 0)
	player.died.connect(_on_player_died)


## Called by main once its screens exist, so these draw above them.
func build(main: Node) -> void:
	_status = STATUS_BAR.new()
	add_child(_status)
	_status.setup(main)
	wave_timer = WAVE_TIMER.new()
	add_child(wave_timer)
	wave_timer.setup(main)
	inventory = INVENTORY.new()
	add_child(inventory)
	inventory.setup(main)
	end_screen = END_SCREEN.new()
	add_child(end_screen)


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	if _status == null:
		return
	_status.refresh()
	wave_timer.refresh()
	var map: Control = get_parent().get("_map_screen")
	_weapons.visible = map == null or not map.visible
	_weapons.refresh()


## Lights up the newest Charm.
func charm_gained() -> void:
	_status.refresh()
	var slots: Array[int] = [player.charms.size() - 1]
	_status.pulse(slots)


## Slots of the Charms that shaped a hit, left to right.
func charms_fired(slots: Array[int]) -> void:
	_status.pulse(slots)


func _on_player_died() -> void:
	inventory.close()
	show_end("GAME OVER", "You reached Act %d, room %d." % [get_parent().act, get_parent().current_room], [
		{"text": "Retry", "action": get_tree().reload_current_scene},
		{"text": "Main Menu", "action": get_parent().to_menu},
	])


func show_end(heading: String, detail: String, options: Array) -> void:
	get_viewport().gui_release_focus()
	end_screen.open(heading, detail, options)
