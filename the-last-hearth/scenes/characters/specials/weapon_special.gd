class_name WeaponSpecial
extends Node2D
## Base of a weapon's special move (C1, right mouse button). PlayerAttack creates one child per
## carried weapon (WeaponData.special_id) and forwards the special presses to it. A special has its
## own cooldown and never costs Warmth. Sub-classes override the hooks below.

## Set by PlayerAttack when it creates the special.
var attack: PlayerAttack = null
var weapon: WeaponData = null
var cooldown_left: float = 0.0


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)
	_tick(delta)


## Special button pressed toward `direction`. Returns true when something started.
func press(_direction: Vector2) -> bool:
	return false


## Special button released (hold specials).
func release() -> void:
	pass


## True while the special is running (blocks normal attacks and another special).
func is_busy() -> bool:
	return false


## True while normal attacks are impossible (also when idle, e.g. the thrown knife is away).
func blocks_attack() -> bool:
	return is_busy()


## True while hits do not stagger Maren (she still takes damage).
func is_uninterruptible() -> bool:
	return false


## Movement speed multiplier while it runs (or while it changes how Maren moves).
func move_factor() -> float:
	return 1.0


## True when a dodge may cancel it now.
func can_dodge() -> bool:
	return not is_busy()


## Maren was hit. Returns true when the special was interrupted.
func interrupt() -> bool:
	return false


## Stops everything at once (dodge, weapon change, death). No cooldown penalty by default.
func cancel() -> void:
	pass


## 0..1 of the cooldown still to wait (HUD).
func get_cooldown_ratio() -> float:
	return clampf(cooldown_left / maxf(weapon.special_cooldown if weapon != null else 1.0, 0.01), 0.0, 1.0)


func _tick(_delta: float) -> void:
	pass
