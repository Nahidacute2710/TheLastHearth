class_name HammerCharge
extends RefCounted
## The Smith Hammer's 3-level charge (C1.3, split from player_attack.gd for TECH-010): how long the
## attack button has been held and the level reached. Pure timing, no nodes; PlayerAttack swings.

## Seconds held (< 0: not charging).
var held: float = -1.0
var level: int = 0


func begin() -> void:
	held = 0.0
	level = 0
	EventBus.sfx_requested.emit(&"charge_up")


func cancel() -> void:
	held = -1.0
	level = 0


func is_active() -> bool:
	return held >= 0.0


## Adds `delta`; a level reached plays its sound. Returns true when the charge must release itself
## (held to WeaponData.charge_auto_release).
func tick(weapon: WeaponData, delta: float) -> bool:
	held += delta
	var reached: int = 0
	for needed: float in weapon.charge_levels:
		if held >= needed:
			reached += 1
	if reached > level:
		level = reached
		EventBus.sfx_requested.emit(StringName("charge_lv%d" % mini(level, 3)))
	return held >= weapon.charge_auto_release


## 0..1 toward the top level, 0 when not charging.
func ratio(weapon: WeaponData) -> float:
	if held < 0.0 or weapon == null or not weapon.can_charge():
		return 0.0
	return clampf(held / maxf(weapon.charge_levels[weapon.charge_levels.size() - 1], 0.01), 0.0, 1.0)
