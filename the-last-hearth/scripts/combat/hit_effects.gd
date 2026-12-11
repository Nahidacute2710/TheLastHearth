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


func is_empty() -> bool:
	return armor_break <= 0.0 and stun <= 0.0 and armored_flinch <= 0.0
