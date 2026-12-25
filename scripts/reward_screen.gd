extends ColorRect
## Room-cleared reward popup, with the "replace which slot?" second step.

signal picked(index: int)
signal slot_chosen(slot: int)

const UI := preload("res://scripts/ui.gd")

var title := ""
var buttons: Array[Button] = [] # the current step's buttons

var _box: VBoxContainer
var _options: Array[String] = []


func _ready() -> void:
	color = Color(0, 0, 0, 0.6)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = UI.popup(self)
	visible = false


func open(heading: String, options: Array[String]) -> void:
	title = heading
	_options = options
	show_choices()
	visible = true


func show_choices() -> void:
	_start(title)
	for i in _options.size():
		_add(_options[i], picked.emit.bind(i))


## Slots holding the new card's damage type are the only ones it may replace.
func show_slots(hand: Array, card: WeaponCard) -> void:
	_start("Replace which slot?\n%s (%s)" % [card.card_name, WeaponCard.DamageType.keys()[card.damage_type].capitalize()])
	var match_slot := -1
	for i in hand.size():
		if hand[i].damage_type == card.damage_type:
			match_slot = i
	for i in hand.size():
		var b := _add("Replace Slot %d: %s" % [i + 1, hand[i].card_name], slot_chosen.emit.bind(i))
		b.disabled = match_slot != -1 and i != match_slot
	_add("Cancel", show_choices)


func _start(heading: String) -> void:
	UI.clear(_box)
	buttons.clear()
	_box.add_child(UI.label(heading, 28, 560, UI.GOLD))


func _add(text: String, action: Callable) -> Button:
	var b := UI.button(text, action, 560)
	_box.add_child(b)
	buttons.append(b)
	return b
