class_name Charm
extends Resource

const MAX := 5 # slots

enum EffectType { FLAT_DMG, MULT_DMG, LAST_SHOT_FLAT, SWAP_MULT, KILL_STACK_FLAT }

@export var charm_name: String = ""
@export var description: String = ""
@export var effect_type: EffectType = EffectType.FLAT_DMG
@export var value: float = 0.0
