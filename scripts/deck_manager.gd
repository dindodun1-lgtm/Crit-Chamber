extends Node

signal changed

const HAND_SIZE := 3

var draw_pile: Array[WeaponCard] = []
var hand: Array[WeaponCard] = []
var discard_pile: Array[WeaponCard] = []
var active_slot := 0
var charges: Array[int] = [0, 0, 0]


func _ready() -> void:
	randomize()
	_build_starter_deck()
	draw_pile.shuffle()
	hand.resize(HAND_SIZE)
	for i in HAND_SIZE:
		_fill_slot(i)
	changed.emit()


func add_card(card: WeaponCard) -> void:
	draw_pile.append(card)
	draw_pile.shuffle()
	changed.emit()


func set_active(slot: int) -> void:
	active_slot = clampi(slot, 0, HAND_SIZE - 1)
	changed.emit()


## Fires the active card. Returns the card used, or null if the slot is empty.
func fire() -> WeaponCard:
	var card := hand[active_slot]
	if card == null:
		return null
	charges[active_slot] -= 1
	if charges[active_slot] <= 0:
		_replace(active_slot)
	else:
		changed.emit()
	return card


func discard_active() -> void:
	if hand[active_slot] != null:
		_replace(active_slot)


func _replace(slot: int) -> void:
	discard_pile.append(hand[slot])
	hand[slot] = null
	_fill_slot(slot)
	changed.emit()


func _fill_slot(slot: int) -> void:
	var card := _take_card(slot)
	hand[slot] = card
	charges[slot] = card.max_charges if card else 0


# Draws a card whose damage_type is not held by the other hand slots.
# Reshuffles the discard pile when the draw pile has no unique type.
# Duplicates are only allowed when no unique type exists in draw + discard.
func _take_card(slot: int) -> WeaponCard:
	var banned := _banned_types(slot)
	var idx := _find_unique(draw_pile, banned)
	if idx == -1 and not discard_pile.is_empty():
		draw_pile.append_array(discard_pile)
		discard_pile.clear()
		draw_pile.shuffle()
		idx = _find_unique(draw_pile, banned)
	if idx == -1:
		idx = 0 if not draw_pile.is_empty() else -1
	if idx == -1:
		return null
	return draw_pile.pop_at(idx)


func _banned_types(slot: int) -> Array:
	var out: Array = []
	for i in HAND_SIZE:
		if i != slot and hand[i] != null:
			out.append(hand[i].damage_type)
	return out


func _find_unique(pile: Array[WeaponCard], banned: Array) -> int:
	for i in pile.size():
		if not banned.has(pile[i].damage_type):
			return i
	return -1


func _build_starter_deck() -> void:
	var D := WeaponCard.DamageType
	var S := WeaponCard.AttackStyle
	draw_pile = [
		_make("Crossbow", D.PIERCING, S.PROJECTILE, 6, 6, 1.0),
		_make("Flintlock Pistol", D.PIERCING, S.PROJECTILE, 9, 4, 0.8),
		_make("Handaxe", D.SLASHING, S.MELEE_SLASH, 7, 6, 1.2),
		_make("Short Sword", D.SLASHING, S.MELEE_SLASH, 5, 8, 1.5),
		_make("Club", D.BLUDGEONING, S.MELEE_SLASH, 8, 5, 0.9),
	]


func _make(card_name: String, dtype: WeaponCard.DamageType, style: WeaponCard.AttackStyle, dmg: int, charge_count: int, rate: float) -> WeaponCard:
	var c := WeaponCard.new()
	c.card_name = card_name
	c.damage_type = dtype
	c.attack_style = style
	c.base_damage = dmg
	c.max_charges = charge_count
	c.fire_rate = rate
	return c
