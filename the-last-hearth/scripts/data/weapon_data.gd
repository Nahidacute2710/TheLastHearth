class_name WeaponData
extends ItemData
## Melee weapon stats. All values are starting values to tune by playtesting.
## Damage is in "half hits": enemy health was doubled in L3 so a light weapon can do 1.

@export var damage: int = 2
## Seconds between swings.
@export var attack_cooldown: float = 0.35
## Knockback speed (px/s) given to the target.
@export var knockback: float = 160.0
## Seconds the hitbox is active during a swing.
@export var hit_active_time: float = 0.1
## Seconds the swing visual is shown and movement is slowed.
@export var swing_duration: float = 0.15
## Movement speed multiplier while swinging.
@export var swing_move_factor: float = 0.4
## Freeze of all entities when the swing lands (hit-stop).
@export var hit_stop_time: float = 0.05

@export_group("Reach")
## Distance (px) from the weapon pivot to the centre of the hit circle.
@export var reach: float = 14.0
## Radius (px) of the hit circle.
@export var hit_radius: float = 11.0
## Colour of the swing arc, so each weapon reads differently.
@export var swing_tint: Color = Color.WHITE

@export_group("Mining")
## Damage to ore veins per swing (a vein has 6 health).
@export var mining_damage: int = 2
## Damage to fallen trunks per swing (R3; a trunk has 8 health); -1 = same as mining_damage.
@export var chopping_damage: int = -1

@export_group("Swing chain")
## R3: every this-many normal swings in a row (each within combo_window of the last) is a chain
## finisher with combo_damage_bonus extra damage and combo_knockback_bonus. 0 = no chain.
@export var combo_every: int = 0
## Seconds after a swing within which the next swing continues the chain.
@export var combo_window: float = 0.8
@export var combo_damage_bonus: int = 0
@export var combo_knockback_bonus: float = 0.0

@export_group("Charge attack")
## Seconds the attack button must be held for a charged swing (shorter = normal swing on release).
@export var charge_time: float = 0.6
## Movement speed multiplier while charging.
@export var charge_move_factor: float = 0.5
@export var charged_damage: int = 4
@export var charged_knockback: float = 300.0
## Hit circle radius multiplier of the charged swing (the circle also moves out to keep its back edge).
@export var charged_size_factor: float = 1.5
## Ore damage multiplier of the charged swing.
@export var charged_mining_factor: int = 2

@export_group("Forge")
## Chance (0..1) that a swing is critical: its damage is multiplied by crit_multiplier. 0 on every
## base weapon; forge upgrades add it (S0).
@export var crit_chance: float = 0.0
@export var crit_multiplier: float = 2.0
## Forge levels, in order (S0). Level n = the first n upgrades.
@export var upgrades: Array[WeaponUpgrade] = []

@export_group("Rack")
## Gold to buy it at the tavern weapon rack (0 = free).
@export var price: int = 0
## Short description shown on the weapon rack.
@export var description_key: StringName = &""


## Damage this weapon deals to a fallen trunk with a normal swing.
func get_chopping_damage() -> int:
	return chopping_damage if chopping_damage >= 0 else mining_damage


func max_forge_level() -> int:
	return upgrades.size()


## Upgrade bought at forge level `level` + 1 (`level` = current level), or null at the maximum.
func get_upgrade(level: int) -> WeaponUpgrade:
	return upgrades[level] if level >= 0 and level < upgrades.size() else null

