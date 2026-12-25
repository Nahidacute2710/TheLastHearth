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

@export_group("D1 combat v2")
## Short step forward (px) as the blow comes out; stops in front of an enemy.
@export var lunge: float = 0.0
## The blow lands this many times (a flurry), with a short gap.
@export var repeats: int = 1
## Extra crack put on a creature (COMBAT_V2.md §3.1), on top of the crack from damage.
@export var crack: float = 0.0
@export var armor_break: float = 0.0
@export var stun: float = 0.0
## Always critical (knife swap-in).
@export var always_crit: bool = false
## The next press lands on the combo's finisher (axe after a parry).
@export var opens_finisher: bool = false

@export_group("D2 finishers")
## Name on the weapon rack's move list.
@export var name_key: StringName = &""
## Jumps back (px) as the blow lands.
@export var hop_back: float = 0.0
## Goes through creatures instead of stopping in front of them, unhurt on the way.
@export var pass_through: bool = false
## Seconds what it hits burns.
@export var burn: float = 0.0
## The last hit of a flurry is critical.
@export var last_crit: bool = false
## A second, heavier beat that follows by itself.
@export var follow: AttackStep = null
## What the blow leaves in the world: &"" , &"embers" (a fan of sparks), &"crack" (split floor), &"wind".
@export var trace: StringName = &""
