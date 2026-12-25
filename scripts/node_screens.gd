extends Control
## Shop, Event and Rest choice box: a title over a column of buttons.

signal closed
signal ambush # cursed chest released an enemy

const WEAPON_PRICE := 50
const CHARM_PRICE := 75
const REST_HEAL := 3
const UPGRADE_DMG := 2
const MAX_CHARMS := 5

const ACT_SCALING := preload("res://scripts/act_scaling.gd")
const UI := preload("res://scripts/ui.gd")

var _main: Node
var _box: VBoxContainer
var _stock: Array[Dictionary] = []


func setup(main: Node) -> void:
	_main = main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = UI.popup(self, 0.45) # on the right; main.gd pans the camera so the room stays in view
	visible = false


## options: [{"text", "action": Callable, "disabled" (optional)}]
func _show(title: String, options: Array) -> void:
	UI.clear(_box)
	_box.add_child(UI.label(title, 26, 520, UI.GOLD))
	for o: Dictionary in options:
		var b := UI.button(o.text, o.action)
		b.disabled = o.get("disabled", false)
		_box.add_child(b)
	visible = true


func _close() -> void:
	visible = false
	closed.emit()


func _result(text: String) -> void:
	_show(text, [{"text": "Continue", "action": _close}])


func _pick_slot(title: String, allowed: Callable, chosen: Callable, back: Callable) -> void:
	var options: Array = []
	for i in _main.deck.hand.size():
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
			var text := "%d gold - %s (%s, %d dmg, %d charges)" % [WEAPON_PRICE, w.card_name, type_name, w.base_damage, w.max_charges]
			var owned: int = _main.deck.slot_of(w)
			if owned >= 0:
				text = "%d gold - %s (UPGRADE +%d dmg)" % [WEAPON_PRICE, _main.deck.hand[owned].card_name, UPGRADE_DMG]
			options.append({
				"text": text,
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
	var owned: int = _main.deck.slot_of(w)
	if owned >= 0:
		_main.gold -= WEAPON_PRICE
		_stock.erase(item)
		_main.deck.upgrade(owned, UPGRADE_DMG)
		_show_shop()
		return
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
				{"text": "Open it (60%%: +%d gold, 40%%: something bursts out)" % ACT_SCALING.gold(40, _main.act), "action": _open_chest},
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
		var found := ACT_SCALING.gold(40, _main.act)
		_main.gold += found
		_result("Gold! +%d" % found)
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
