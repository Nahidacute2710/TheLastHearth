class_name SwingStats
extends RefCounted
## Numbers of one combo step (split from player_attack.gd for TECH-010): damage, hit effects and
## the backstab test. Static and node-free so they can be tested alone.


## Damage of `step` before the critical roll: weapon + step + dish + finisher + charge bonuses.
static func step_damage(weapon: WeaponData, step: AttackStep, charge_level: int, food_bonus: int) -> int:
	var damage: int = weapon.damage + step.damage_bonus + food_bonus
	if step.finisher:
		damage += weapon.finisher_damage_bonus
	if charge_level > 0:
		damage += weapon.charge_damage_bonus
	return damage


## Armoured flinch of the step plus the hammer's armor break / stun at `charge_level` , and which weapon it was.
static func step_effects(weapon: WeaponData, step: AttackStep, charge_level: int) -> HitEffects:
	var effects: HitEffects = HitEffects.new()
	effects.armored_flinch = step.armored_flinch
	if charge_level > 0 and charge_level <= weapon.charge_armor_break.size():
		effects.armor_break = weapon.charge_armor_break[charge_level - 1]
	if charge_level > 0 and charge_level <= weapon.charge_stun.size():
		effects.stun = weapon.charge_stun[charge_level - 1]
	effects.armor_break = maxf(effects.armor_break, step.armor_break)
	effects.stun = maxf(effects.stun, step.stun)
	effects.crack = step.crack
	effects.armor_crack_factor = weapon.armor_crack_factor
	effects.burn = step.burn
	effects.weapon_id = weapon.id
	return effects


## True when `attacker_at` is inside the weapon's backstab cone behind an unarmoured `enemy`.
static func is_backstab(weapon: WeaponData, attacker_at: Vector2, enemy: Enemy) -> bool:
	if weapon == null or weapon.backstab_bonus <= 0 or enemy == null or enemy.has_active_armor():
		return false
	var to_attacker: Vector2 = (attacker_at - enemy.global_position).normalized()
	return to_attacker.dot(-enemy.get_facing()) >= cos(deg_to_rad(weapon.backstab_cone * 0.5))
