extends Control
## Shop, Event and Rest choice box: a title over a column of buttons.

signal closed
signal ambush # cursed chest released an enemy

const WEAPON_PRICE := 50
const CHARM_PRICE := 75
const REST_HEAL := 3
const UPGRADE_STEP := 40 # a duplicate costs this much more per DMG level already bought
const TUNE_PRICE := 60
const TUNE_STEP := 30 # per SPD level already bought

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


func _pick_slot(title: String, allowed: Callable, chosen: Callable, back: Callable, label := Callable()) -> void:
	var options: Array = []
	for i in _main.deck.hand.size():
		options.append({"text": label.call(i) if label.is_valid() else "Slot %d: %s" % [i + 1, _main.deck.hand[i].title()], "disabled": not allowed.call(i), "action": chosen.bind(i)})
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
	_stock.append({"tune": true})
	_show_shop()


func _show_shop() -> void:
	var options: Array = []
	for item in _stock:
		if item.has("weapon"):
			var w: WeaponCard = item.weapon
			var type_name: String = WeaponCard.DamageType.keys()[w.damage_type].capitalize()
			var price := WEAPON_PRICE
			var maxed := false
			var text := "%d gold - %s (%s, %d dmg, %d charges)" % [price, w.card_name, type_name, w.base_damage, w.max_charges]
			var owned: int = _main.deck.slot_of(w)
			if owned >= 0:
				var mine: WeaponCard = _main.deck.hand[owned]
				price = _duplicate_price(mine)
				maxed = not mine.can_damage()
				text = "%s - DMG already maxed" % mine.title() if maxed else "%d gold - %s (UPGRADE to DMG +%d)" % [price, mine.title(), mine.dmg_level + 1]
			options.append({
				"text": text,
				"disabled": maxed or _main.gold < price,
				"action": _buy_weapon.bind(item),
			})
		elif item.has("charm"):
			var ch: Charm = item.charm
			var count: int = _main.player.charms.size()
			var full := count >= Charm.MAX
			options.append({
				"text": "Charms full (%d/%d) - can't buy %s" % [count, Charm.MAX, ch.charm_name] if full else "%d gold - %s (%s)  [Charms %d/%d]" % [CHARM_PRICE, ch.charm_name, ch.description, count, Charm.MAX],
				"disabled": full or _main.gold < CHARM_PRICE,
				"action": _buy_charm.bind(item),
			})
		else:
			var cheapest := -1
			for card: WeaponCard in _main.deck.hand:
				if card.can_speed() and (cheapest < 0 or _tune_price(card) < cheapest):
					cheapest = _tune_price(card)
			options.append({
				"text": "Speed tune-up - both weapons maxed" if cheapest < 0 else "Speed tune-up (+1 SPD, faster fire and reload) - from %d gold" % cheapest,
				"disabled": cheapest < 0 or _main.gold < cheapest,
				"action": _choose_tune.bind(item),
			})
	options.append({"text": "Leave", "action": _close})
	_show("Shop - you have %d gold" % _main.gold, options)


func _duplicate_price(card: WeaponCard) -> int:
	return WEAPON_PRICE + UPGRADE_STEP * card.dmg_level


func _tune_price(card: WeaponCard) -> int:
	return TUNE_PRICE + TUNE_STEP * card.spd_level


func _choose_tune(item: Dictionary) -> void:
	var hand: Array = _main.deck.hand
	_pick_slot("Speed up which weapon?",
		func(i: int) -> bool: return hand[i].can_speed() and _main.gold >= _tune_price(hand[i]),
		func(i: int) -> void:
			visible = false
			_stock.erase(item)
			var price := _tune_price(hand[i])
			await _main.cutscene.shop_tune(_art(hand[i]), _pay.bind(price), _main.deck.upgrade.bind(i, true))
			_show_shop(),
		_show_shop,
		func(i: int) -> String:
			var price := "%d gold" % _tune_price(hand[i]) if hand[i].can_speed() else "SPD maxed"
			return "Slot %d: %s - %s" % [i + 1, hand[i].title(), price])


func _buy_weapon(item: Dictionary) -> void:
	var w: WeaponCard = item.weapon
	var owned: int = _main.deck.slot_of(w)
	if owned >= 0:
		visible = false
		_stock.erase(item)
		await _main.cutscene.shop_sharpen(_art(w), _pay.bind(_duplicate_price(_main.deck.hand[owned])), _main.deck.upgrade.bind(owned))
		_show_shop()
		return
	_pick_slot("Replace which slot?",
		func(i: int) -> bool: return _main.deck.can_equip(i, w),
		func(i: int) -> void:
			visible = false
			_stock.erase(item)
			await _main.cutscene.shop_sell(_art(w), _pay.bind(WEAPON_PRICE), _main.deck.equip.bind(i, w))
			_show_shop(),
		_show_shop)


func _buy_charm(item: Dictionary) -> void:
	visible = false
	_stock.erase(item)
	await _main.cutscene.shop_sell(_main.cutscene.TOKEN, _pay.bind(CHARM_PRICE), func() -> void:
		_main.player.charms.append(item.charm)
		_main.get_node("HUD").charm_gained())
	_show_shop()


func _pay(price: int) -> void:
	_main.gold -= price


func _art(card: WeaponCard) -> Texture2D:
	return load(Sprites.DIR + "weapon_" + card.sprite_name + ".png")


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
			var offer := "Offer 3 HP for a random Charm"
			if player.charms.size() >= Charm.MAX:
				offer = "Charms full (%d/%d) - the altar can give you nothing" % [player.charms.size(), Charm.MAX]
			_show("A blood altar hungers.", [
				{"text": offer,
					"disabled": player.hp <= 3 or player.charms.size() >= Charm.MAX or _unowned_charms().is_empty(),
					"action": _offer_blood},
				leave,
			])
		2:
			_show("A gambler shuffles his cards.", [
				{"text": "Bet 20 gold (50%: win 50)", "disabled": _main.gold < 20, "action": _gamble},
				leave,
			])


func _open_chest() -> void:
	visible = false
	if randf() < 0.6:
		var found := ACT_SCALING.gold(40, _main.act)
		await _main.cutscene.chest_gold(func() -> void: _main.gold += found)
		_result("Gold! +%d" % found)
	else:
		await _main.cutscene.chest_ambush()
		ambush.emit()


func _offer_blood() -> void:
	var charm: Charm = _unowned_charms().pick_random()
	visible = false
	await _main.cutscene.altar_offer(
		func() -> void: _main.player.hp -= 1, # once per heart, three hearts
		func() -> void: _main.player.charms.append(charm))
	_result("You gain %s (%s)" % [charm.charm_name, charm.description])


func _gamble() -> void:
	visible = false
	_main.gold -= 20
	var won := randf() < 0.5
	await _main.cutscene.gamble(won, func() -> void: _main.gold += 50)
	if won:
		_result("You win 50 gold!")
	else:
		_result("You lose your bet.")


# --- Rest

func open_rest() -> void:
	var hand: Array = _main.deck.hand
	_show("A quiet campfire.", [
		{"text": "Rest (heal %d HP)" % REST_HEAL, "action": _rest},
		{"text": "Sharpen a weapon (+%d damage)" % WeaponCard.DMG_PER_LEVEL, "action": _choose_upgrade.bind(false),
			"disabled": not hand.any(func(c: WeaponCard) -> bool: return c.can_damage())},
		{"text": "Tune a weapon (+1 attack speed)", "action": _choose_upgrade.bind(true),
			"disabled": not hand.any(func(c: WeaponCard) -> bool: return c.can_speed())},
	])


func _rest() -> void:
	var player: Node = _main.player
	visible = false
	var hearts := mini(REST_HEAL, player.max_hp - player.hp)
	await _main.cutscene.camp_sleep(hearts, func() -> void: player.hp += 1)
	_close()


func _choose_upgrade(speed: bool) -> void:
	_pick_slot("Tune which weapon?" if speed else "Sharpen which weapon?",
		func(i: int) -> bool: return _main.deck.hand[i].can_speed() if speed else _main.deck.hand[i].can_damage(),
		_upgrade.bind(speed), open_rest)


func _upgrade(slot: int, speed: bool) -> void:
	visible = false
	await _main.cutscene.camp_forge(_art(_main.deck.hand[slot]), speed, _main.deck.upgrade.bind(slot, speed))
	_close()
