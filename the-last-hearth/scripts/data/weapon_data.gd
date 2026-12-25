class_name WeaponData
extends ItemData
## Melee weapon (C1 redesign, docs/redesign/WEAPONS.md). Each weapon has its own combo of
## AttackStep (startup / active / recovery), its own chaining rule (chain window, rhythm window or
## hold-to-repeat) and its own special (right mouse button, own cooldown). Only weapons with
## charge_levels charge (the Smith Hammer). All values are starting values 🧪.
## Damage is in "half hits": a step deals damage + its damage_bonus.

## Base damage every step adds its bonus to (forge upgrades raise it).
@export var damage: int = 2
## Freeze of all entities when a hit lands (hit-stop).
@export var hit_stop_time: float = 0.05
## Colour of the swing arc, so each weapon reads differently.
@export var swing_tint: Color = Color.WHITE
## Movement speed multiplier during a step (startup to recovery).
@export var swing_move_factor: float = 0.45
## Sound when it lands on flesh, and on an enemy whose super armour holds (P1 hit feel).
@export var hit_sfx: StringName = &"hit"
@export var armored_hit_sfx: StringName = &"hit"

@export_group("Combo")
## The combo in order. Pressing again within the chain rule goes to the next step; after the last
## step it starts over.
@export var combo: Array[AttackStep] = []
## Seconds after a step's active part within which a press continues the combo (0 = only presses
## buffered during the step). Ignored when rhythm_max > 0.
@export var chain_window: float = 0.45
## Rhythm chaining (Woodcutter Axe): the next press must come between rhythm_min and rhythm_max
## seconds after the previous step started. Earlier = "eager": back to step 1 with eager_penalty
## more recovery. 0 = no rhythm.
@export var rhythm_min: float = 0.0
@export var rhythm_max: float = 0.0
@export var eager_penalty: float = 0.1
## Holding the attack button keeps swinging (Kitchen Cleaver).
@export var hold_repeats: bool = false
## Forge: multiplies every step time (0.9 = 10 % faster).
@export var timing_factor: float = 1.0
## Forge: added to every step's hit radius.
@export var radius_bonus: float = 0.0
## Forge: added to every step's knockback.
@export var knockback_bonus: float = 0.0
## Forge: extra damage on the finisher step (AttackStep.finisher).
@export var finisher_damage_bonus: int = 0

## C1: Warmth gained per creature a normal hit lands on 🧪 (4; the twice-as-fast cleaver 2).
@export var warmth_per_hit: int = 4

@export_group("Openings (D1)")
## Blow used instead of the combo's first step right after a dodge, after a parry, and when this
## weapon is swapped in during a combo.
@export var dodge_step: AttackStep = null
@export var parry_step: AttackStep = null
@export var swap_step: AttackStep = null

## D2 (COMBAT_V2.md §8.4): the right mouse button inside a combo. [0] after the first blow (move),
## [1] after the second (wide), [2] after the third or later (one target).
@export var finishers: Array[AttackStep] = []

@export_group("Backstab")
## Hits on an unarmoured enemy from behind (inside a cone of backstab_cone degrees around its back)
## always crit: + backstab_bonus damage. 0 = no backstab.
@export var backstab_bonus: int = 0
@export var backstab_cone: float = 120.0

@export_group("Charge")
## Seconds held for each charge level (Smith Hammer: 0.5 / 1.0 / 1.6). Empty = no charge: the
## attack button swings on press.
@export var charge_levels: PackedFloat32Array = PackedFloat32Array()
## The swing released at each level (same size as charge_levels).
@export var charge_steps: Array[AttackStep] = []
## Armor break and stun (s) of each level's swing.
@export var charge_armor_break: PackedFloat32Array = PackedFloat32Array()
@export var charge_stun: PackedFloat32Array = PackedFloat32Array()
## From this level on, a hit while charging does not stagger (the charge is still lost).
@export var charge_steady_level: int = 3
@export var charge_move_factor: float = 0.35
## Held this long, the top level swings by itself.
@export var charge_auto_release: float = 2.4
## Forge: added to every charged swing.
@export var charge_damage_bonus: int = 0

@export_group("Special")
## Right mouse button move: &"armor_break", &"knife_throw", &"ground_slam", &"axe_spin".
@export var special_id: StringName = &""
## Seconds before the special can be used again.
@export var special_cooldown: float = 6.0
## A special pressed this long before the current step's swing ends fires right after it (input buffer).
@export var special_buffer: float = 0.2

@export_group("Dodge")
## Multiplies the dodge distance / cooldown while this weapon is carried.
@export var dodge_distance_factor: float = 1.0
@export var dodge_cooldown_factor: float = 1.0

@export_group("Character (D2.1)")
## Every blow that lands shakes the floor (hammer): whatever else stands within quake_radius of the
## one it hit takes quake_damage and quake_crack, and loses its footing, armoured or not. 0 = no quake.
@export var quake_radius: float = 0.0
@export var quake_damage: int = 0
@export var quake_crack: float = 0.0
@export var quake_flinch: float = 0.3
## Combo blows cut one creature at a time (cleaver): little help against a ring of them.
@export var single_target: bool = false
## Recovery of the combo blows while crowd_count or more creatures stand close around Maren.
@export var crowd_factor: float = 1.0
@export var crowd_count: int = 3
## Extra damage of the combo blows in the same case (axe: the more of them, the better it bites).
@export var crowd_damage: int = 0
## Crack put on a creature whose armour holds is multiplied by this (cleaver: it skids off;
## pickaxe: made for shells).
@export var armor_crack_factor: float = 1.0
## Extra damage to creatures of wood (EnemyData.wooden): the axe.
@export var wood_bonus: int = 0

@export_group("Mining")
## Damage to ore veins per normal hit (a vein has 6 health).
@export var mining_damage: int = 2
## Damage to fallen trunks per hit (R3; a trunk has 8 health); -1 = same as mining_damage.
@export var chopping_damage: int = -1

@export_group("Forge")
## Chance (0..1) that a hit is critical: damage × crit_multiplier. 0 on every base weapon.
@export var crit_chance: float = 0.0
@export var crit_multiplier: float = 2.0
## Forge levels, in order (S0). Level n = the first n upgrades.
@export var upgrades: Array[WeaponUpgrade] = []
## D2 (§8.6): the two ways the last forge level can go; `branch` is the one chosen (&"" = none yet).
@export var branches: Array[StringName] = []
var branch: StringName = &""

@export_group("Rack")
## Before C4.1: gold to buy it at the weapon rack. Now only "0 = the free starting weapon"; new
## weapons are forged from blueprints (craft_* below).
@export var price: int = 0
## Short description shown on the weapon rack.
@export var description_key: StringName = &""

@export_group("Blueprint")
## C4.1: world flag of the blueprint (chest, mini-boss); &"" = known once its area is open.
@export var blueprint_flag: StringName = &""
## Cost of forging it at the Forge (gold, Ember Coal and Ash Wood from the stash).
@export var craft_gold: int = 0
@export var craft_coal: int = 0
@export var craft_wood: int = 0


## Damage this weapon deals to a fallen trunk with a normal hit.
func get_chopping_damage() -> int:
	return chopping_damage if chopping_damage >= 0 else mining_damage


func can_charge() -> bool:
	return not charge_levels.is_empty() and charge_steps.size() == charge_levels.size()


## Distance from Maren's weapon pivot to the far edge of the first step's hit circle (bots, AI).
func get_reach() -> float:
	if combo.is_empty():
		return 0.0
	return combo[0].reach + combo[0].hit_radius + radius_bonus


## Seconds one full step of the first combo hit takes (startup + active + recovery).
func get_first_step_time() -> float:
	if combo.is_empty():
		return 0.0
	return (combo[0].startup + combo[0].active + combo[0].recovery) * timing_factor


func max_forge_level() -> int:
	return upgrades.size()


## Upgrade bought at forge level `level` + 1 (`level` = current level), or null at the maximum.
func get_upgrade(level: int) -> WeaponUpgrade:
	return upgrades[level] if level >= 0 and level < upgrades.size() else null
