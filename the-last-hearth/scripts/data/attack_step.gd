class_name AttackStep
extends Resource
## One hit of a weapon's combo (C1): startup (no damage yet), active (hitbox on), recovery (no new
## swing unless the combo continues; a dodge cancels it). Damage is added to WeaponData.damage, so
## forge upgrades raise every step. All values are starting values 🧪 (docs/redesign/WEAPONS.md).

@export var startup: float = 0.1
@export var active: float = 0.08
@export var recovery: float = 0.18
## Distance (px) from the weapon pivot to the centre of the hit circle.
@export var reach: float = 14.0
## Radius (px) of the hit circle.
@export var hit_radius: float = 11.0
## Added to WeaponData.damage.
@export var damage_bonus: int = 0
@export var knockback: float = 160.0
## Added to WeaponData.mining_damage / chopping damage for this step.
@export var mining_bonus: int = 0
## Width of the drawn swing arc in degrees (visual only; the hit is the circle).
@export var arc_degrees: float = 120.0
## Seconds an armoured enemy still flinches (no stun) when hit by this step; 0 = none.
@export var armored_flinch: float = 0.0
## Played when the step's hit goes out.
@export var sfx: StringName = &"swing"
## Last step of the combo (chain finisher): brighter arc, WeaponData.finisher_damage_bonus.
@export var finisher: bool = false
