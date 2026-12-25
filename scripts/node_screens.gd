extends Control
## Shop, Event and Rest choice box: a title over a column of buttons.

signal closed
signal ambush # cursed chest released an enemy

const WEAPON_PRICE := 50
const CHARM_PRICE := 75
const REST_HEAL := 3
const UPGRADE_DMG := 2
const MAX_CHARMS := 5

var _main: Node
var _box: VBoxContainer
var _stock: Array[Dictionary] = []


func setup(main: Node) -> void:
	_main = main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# a box on the right; main.gd pans the camera so the room stays in view on the left
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.anchor_left = 0.45
	center.offset_bottom = -140.0 # clear of the weapon slots
	add_child(center)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.08, 0.92)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.45, 0.4, 0.47)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	panel.add_child(_box)
	visible = false


## options: [{"text", "action": Callable, "disabled" (optional)}]
func _show(title: String, options: Array) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	_box.add_child(label)
	for o: Dictionary in options:
		var b := Button.new()
		b.text = o.text
		b.disabled = o.get("disabled", false)
		b.custom_minimum_size = Vector2(560, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(o.action)
		_box.add_child(b)
	visible = true


func _close() -> void:
	visible = false
	closed.emit()


func _result(text: String) -> void:
	_show(text, [{"text": "Continue", "action": _close}])


func _pick_slot(title: String, allowed: Callable, chosen: Callable, back: Callable) -> void:
	var options: Array = []
	for i in 3:
		options.append({"text": "Slot %d: %s" % [i + 1, _main.deck.hand[i].card_name], "disabled": not allowed.call(i), "action": chosen.bind(i)})
	options.append({"text": "Cancel", "action": back})
	_show(title, options)


# --- Shop

func open_shop() -> void:
	_stock.clear()
	var weapons: Array[WeaponCard] = ContentPool.draftable_weapons()
	weapons.shuffle()
	for i in 2:
		_stock.append({"weapon": weapons[i]})
	var charms := _unowned_charms()
	if not charms.is_empty():
		_stock.append({"charm": charms.pick_random()})
	_show_shop()


func _show_shop() -> void:
	var options: Array = []
	for item in _stock:
		if item.has("weapon"):
			var w: WeaponCard = item.weapon
			var type_name: String = WeaponCard.DamageType.keys()[w.damage_type].capitalize()
			options.append({
				"text": "%d gold - %s (%s, %d dmg, %d charges)" % [WEAPON_PRICE, w.card_name, type_name, w.base_damage, w.max_charges],
				"disabled": _main.gold < WEAPON_PRICE,
				"action": _buy_weapon.bind(item),
			})
		else:
			var ch: Charm = item.charm
			var full: bool = _main.player.charms.size() >= MAX_CHARMS
			options.append({
				"text": "%d gold - %s (%s)%s" % [CHARM_PRICE, ch.charm_name, ch.description, " - charms full" if full else ""],
				"disabled": full or _main.gold < CHARM_PRICE,
				"action": _buy_charm.bind(item),
			})
	options.append({"text": "Leave", "action": _close})
	_show("Shop - you have %d gold" % _main.gold, options)


func _buy_weapon(item: Dictionary) -> void:
	var w: WeaponCard = item.weapon
	_pick_slot("Replace which slot?",
		func(i: int) -> bool: return _main.deck.can_equip(i, w),
		func(i: int) -> void:
			if _main.deck.equip(i, w):
				_main.gold -= WEAPON_PRICE
				_stock.erase(item)
			_show_shop(),
		_show_shop)


func _buy_charm(item: Dictionary) -> void:
	_main.gold -= CHARM_PRICE
	_main.player.charms.append(item.charm)
	_stock.erase(item)
	_show_shop()


func _unowned_charms() -> Array[Charm]:
	var owned: Array = []
	for c: Charm in _main.player.charms:
		owned.append(c.charm_name)
	var out: Array[Charm] = []
	for c in ContentPool.draftable_charms():
		if not owned.has(c.charm_name):
			out.append(c)
	return out


# --- Event

func open_event(kind: int) -> void:
	var leave := {"text": "Leave", "action": _close}
	match kind: # rolled by main.gd, which builds the matching room
		0:
			_show("A cursed chest rattles in the dark.", [
				{"text": "Open it (60%: +40 gold, 40%: something bursts out)", "action": _open_chest},
				leave,
			])
		1:
			var player: Node = _main.player
			_show("A blood altar hungers.", [
				{"text": "Offer 3 HP for a random Charm",
					"disabled": player.hp <= 3 or player.charms.size() >= MAX_CHARMS or _unowned_charms().is_empty(),
					"action": _offer_blood},
				leave,
			])
		2:
			_show("A gambler shuffles his cards.", [
				{"text": "Bet 20 gold (50%: win 50)", "disabled": _main.gold < 20, "action": _gamble},
				leave,
			])


func _open_chest() -> void:
	if randf() < 0.6:
		_main.gold += 40
		_result("Gold! +40")
	else:
		visible = false
		ambush.emit()


func _offer_blood() -> void:
	var charm: Charm = _unowned_charms().pick_random()
	_main.player.hp -= 3
	_main.player.charms.append(charm)
	_result("You gain %s (%s)" % [charm.charm_name, charm.description])


func _gamble() -> void:
	_main.gold -= 20
	if randf() < 0.5:
		_main.gold += 50
		_result("You win 50 gold!")
	else:
		_result("You lose your bet.")


# --- Rest

func open_rest() -> void:
	_show("A quiet campfire.", [
		{"text": "Rest (heal %d HP)" % REST_HEAL, "action": _rest},
		{"text": "Upgrade a weapon (+%d damage)" % UPGRADE_DMG, "action": _choose_upgrade},
	])


func _rest() -> void:
	var player: Node = _main.player
	player.hp = mini(player.hp + REST_HEAL, player.max_hp)
	_close()


func _choose_upgrade() -> void:
	_pick_slot("Upgrade which weapon?", func(_i: int) -> bool: return true, _upgrade, open_rest)


func _upgrade(slot: int) -> void:
	var card: WeaponCard = _main.deck.hand[slot]
	card.base_damage += UPGRADE_DMG
	card.card_name += "+"
	_main.deck.changed.emit()
	_close()
