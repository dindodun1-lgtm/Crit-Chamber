extends ColorRect
## Game over / act cleared: a heading over buttons that arm after a moment,
## so clicks left over from the fight don't skip it.

const UI := preload("res://scripts/ui.gd")
const ARM_DELAY := 0.8

var buttons: Array[Button] = []

var _box: VBoxContainer


func _ready() -> void:
	color = Color(0, 0, 0, 0.75)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = UI.popup(self)
	visible = false


## options: [{"text", "action": Callable}]
func open(heading: String, detail: String, options: Array) -> void:
	UI.clear(_box)
	buttons.clear()
	_box.add_child(UI.label(heading, 44, 520, UI.GOLD))
	if detail != "":
		_box.add_child(UI.label(detail, 17, 520, UI.DIM))
	for o: Dictionary in options:
		var b := UI.button(o.text, o.action)
		b.disabled = true
		_box.add_child(b)
		buttons.append(b)
	visible = true
	await get_tree().create_timer(ARM_DELAY, true, false, true).timeout
	for b in buttons:
		if is_instance_valid(b):
			b.disabled = false
