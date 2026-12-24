class_name FireParry
extends SkillAction
## "Đỡ Lửa" (D1): no longer a skill on a key but an upgrade of the basic guard, kept from the
## Hollow Foreman. A little more time to turn a blow, and the turned blow burns the attacker.
## Branch A "Tường Than": a plain block burns too. Branch B "Phản Lửa": a parry throws a fan of fire.
## Static: PlayerGuard asks it. Values 🧪 (docs/redesign/COMBAT_V2.md §2.2, §4).

const ID: StringName = &"fire_parry"
const WINDOW_BONUS: float = 0.05
const COUNTER_DAMAGE: int = 3
const COUNTER_KNOCKBACK: float = 160.0
const BURN: float = 2.0
const WALL_BURN: float = 3.0
const FAN_RANGE: float = 62.0
const FAN_HALF_ANGLE: float = 40.0
const FAN_DAMAGE: int = 3
const FAN_CRACK: float = 20.0


static func is_owned() -> bool:
	return GameState.skills.is_unlocked(ID)


static func window_bonus() -> float:
	return WINDOW_BONUS if is_owned() else 0.0


## Fire Parry's counter, plus the Returning Flame whisper's (which works for everyone).
static func counter_damage() -> int:
	var damage: int = COUNTER_DAMAGE if is_owned() else 0
	if GameState.blessings.parry_counter_factor() > 1:
		damage += COUNTER_DAMAGE
	return damage


static func on_parry(player: Player, source: Node2D, facing: Vector2) -> void:
	var damage: int = counter_damage()
	if damage <= 0:
		return
	if source is Enemy and is_instance_valid(source):
		var effects: HitEffects = HitEffects.new()
		effects.burn = BURN if is_owned() else 0.0
		CombatArea.hit((source as Enemy).get_hurtbox(), damage, player.global_position, COUNTER_KNOCKBACK, player, effects)
	if is_owned() and Vfx.enabled():
		SkillFx.flame_burst(player.get_parent(), player.global_position, 26.0)
	if GameState.get_skill_branch(ID) == SkillLoadout.BRANCH_B:
		_fan(player, facing, source)


static func on_block(player: Player, source: Node2D) -> void:
	if not is_owned() or GameState.get_skill_branch(ID) != SkillLoadout.BRANCH_A:
		return
	if source.has_method(&"shoot_down"):
		source.call_deferred(&"shoot_down")
	elif source is Enemy:
		var effects: HitEffects = HitEffects.new()
		effects.burn = WALL_BURN
		CombatArea.hit((source as Enemy).get_hurtbox(), 1, player.global_position, 40.0, player, effects)


static func _fan(player: Player, facing: Vector2, skip: Node2D) -> void:
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy == skip or enemy.is_dead():
			continue
		var to_enemy: Vector2 = enemy.global_position - player.global_position
		if to_enemy.length() > FAN_RANGE or absf(rad_to_deg(facing.angle_to(to_enemy))) > FAN_HALF_ANGLE:
			continue
		var effects: HitEffects = HitEffects.new()
		effects.burn = BURN
		effects.crack = FAN_CRACK
		CombatArea.hit(enemy.get_hurtbox(), FAN_DAMAGE, player.global_position, 140.0, player, effects)
	for i: int in 5:
		var direction: Vector2 = facing.rotated(deg_to_rad(lerpf(-FAN_HALF_ANGLE, FAN_HALF_ANGLE, i / 4.0)))
		SkillFx.flame_burst(player.get_parent(), player.global_position + direction * FAN_RANGE * 0.6, 14.0)
