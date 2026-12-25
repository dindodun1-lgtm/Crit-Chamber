extends Node

signal changed

const SLOTS := 2

var hand: Array[WeaponCard] = []
var charges: Array[int] = [0, 0]
var reload_left: Array[float] = [0.0, 0.0]
var active_slot := 0


func _ready() -> void:
	var D := WeaponCard.DamageType
	var S := WeaponCard.AttackStyle
	var start: Array[WeaponCard] = [
		_make("Crossbow", D.PIERCING, S.PROJECTILE, 6, 6, 1.0, "bow"),
		_make("Handaxe", D.SLASHING, S.MELEE_SLASH, 7, 6, 1.2, "throwing_axe"),
	]
	hand = start
	for i in SLOTS:
		charges[i] = hand[i].max_charges
	changed.emit()


func _process(delta: float) -> void:
	for i in SLOTS:
		if reload_left[i] > 0.0:
			reload_left[i] = maxf(reload_left[i] - delta, 0.0)
			if reload_left[i] == 0.0:
				charges[i] = hand[i].max_charges
				changed.emit()


func swap() -> void:
	set_active((active_slot + 1) % SLOTS)


func set_active(slot: int) -> void:
	active_slot = clampi(slot, 0, SLOTS - 1)
	changed.emit()


## Fires the active slot. Empty slots auto-start a reload instead.
func fire() -> WeaponCard:
	var card := hand[active_slot]
	if reload_left[active_slot] > 0.0:
		return null
	if charges[active_slot] <= 0:
		start_reload(active_slot)
		return null
	charges[active_slot] -= 1
	changed.emit()
	return card


func start_reload(slot: int) -> void:
	if reload_left[slot] > 0.0 or charges[slot] >= hand[slot].max_charges:
		return
	reload_left[slot] = hand[slot].reload_time()
	Sfx.play("reload")
	changed.emit()


## Slot holding the same weapon as `card`, else -1.
func slot_of(card: WeaponCard) -> int:
	for i in SLOTS:
		if hand[i].card_name == card.card_name:
			return i
	return -1


## Adds one damage (or speed) level to a slot's card and refills it.
func upgrade(slot: int, speed := false) -> void:
	if speed:
		hand[slot].upgrade_speed()
	else:
		hand[slot].upgrade_damage()
	charges[slot] = hand[slot].max_charges
	reload_left[slot] = 0.0
	changed.emit()


func can_equip(slot: int, card: WeaponCard) -> bool:
	for i in SLOTS:
		if i != slot and hand[i].damage_type == card.damage_type:
			return false
	return true


## Replaces a slot's card. Refused if another slot already holds that damage_type.
func equip(slot: int, card: WeaponCard) -> bool:
	if not can_equip(slot, card):
		return false
	hand[slot] = card
	charges[slot] = card.max_charges
	reload_left[slot] = 0.0
	changed.emit()
	return true


func _make(card_name: String, dtype: WeaponCard.DamageType, style: WeaponCard.AttackStyle, dmg: int, charge_count: int, rate: float, sprite_name: String) -> WeaponCard:
	var c := WeaponCard.new()
	c.card_name = card_name
	c.damage_type = dtype
	c.attack_style = style
	c.base_damage = dmg
	c.max_charges = charge_count
	c.fire_rate = rate
	c.sprite_name = sprite_name
	return c
