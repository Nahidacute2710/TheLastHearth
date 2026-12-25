class_name HitEffects
extends RefCounted
## Status a hit puts on an enemy besides damage (C1): armor break, stun, short flinch through armor.
## Carried by HitboxComponent.effects; HurtboxComponent hands it to its owner before `hurt`.
## (No static constructor: a script naming its own class leaks at exit.)

## Seconds the target loses its super armor.
var armor_break: float = 0.0
## Seconds the target is stunned (cannot act).
var stun: float = 0.0
## Seconds an armoured target flinches anyway (interrupts its attack, no stun).
var armored_flinch: float = 0.0

## D1: extra crack, on top of the crack from damage (COMBAT_V2.md §3.1).
var crack: float = 0.0
## D1: how the opening was made (&"parry", &"backstab", &"dodge_hit"...): repeated tricks wear off.
var trick: StringName = &""
## D1: weapon that landed it (EnemyData.weak_to), &"" for skills.
var weapon_id: StringName = &""
## D2.1: the crack is multiplied by this while the target's armour holds (a cleaver skids off).
var armor_crack_factor: float = 1.0
## D1: seconds the target burns.
var burn: float = 0.0
## D1, hits on Maren: a guard does not stop it (violet warning).
var unblockable: bool = false


func is_empty() -> bool:
	return armor_break <= 0.0 and stun <= 0.0 and armored_flinch <= 0.0 \
			and crack <= 0.0 and burn <= 0.0
