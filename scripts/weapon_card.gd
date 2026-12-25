class_name WeaponCard
extends Resource

enum DamageType { BLUDGEONING, PIERCING, SLASHING, FIRE, COLD, LIGHTNING, THUNDER, ACID, POISON, RADIANT, NECROTIC, PSYCHIC, FORCE }
enum AttackStyle { MELEE_SLASH, PROJECTILE, SPREAD }

@export var card_name: String = ""
@export var damage_type: DamageType = DamageType.BLUDGEONING
@export var attack_style: AttackStyle = AttackStyle.MELEE_SLASH
@export var base_damage: int = 1
@export var max_charges: int = 1
@export var fire_rate: float = 1.0 # shots per second
