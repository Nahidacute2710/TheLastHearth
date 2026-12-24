extends SkillAction
## "Móc Xích" (move slot): throw a chain up to 112 px toward the aim. A hook ring pulls Maren across
## (over chasms and ash pits); a light enemy is pulled to her; a heavy or armoured one pulls her to
## it. Nothing caught: the chain just comes back. Values 🧪 (SKILLS.md §3 #2).

const RANGE: float = 112.0
## How far off the aim line a target may be and still be caught.
const CATCH_WIDTH: float = 12.0
const CHAIN_SPEED: float = 480.0
const PULL_SPEED: float = 300.0
## Maren stops this far short of an enemy she is pulled to; a pulled enemy lands this far from her.
const STOP_SHORT: float = 14.0
const ENEMY_PULL_TIME: float = 0.18
const ENEMY_PULL_STUN: float = 0.5
const RING_GROUP: StringName = &"hook_ring"
## C6.5: heavy things with a hook ring; only the awakened chain drags them away (haul()).
const HAUL_GROUP: StringName = &"hook_haul"
const PASS_GROUPS: Array[StringName] = [&"chasm", &"ash_pit"]
const CHAIN_COLOR: Color = Color(0.7, 0.7, 0.75)

## D1 branches 🧪.
const TEAR_CRACK: float = 25.0
const TEAR_STUN: float = 0.8
const KICK_DAMAGE: int = 3
const KICK_CRACK: float = 16.0

enum Stage { IDLE, THROW, PULL_SELF, PULL_ENEMY, RETURN }

var stage: Stage = Stage.IDLE
## What the last chain caught: &"ring", &"light", &"heavy", &"haul" or &"" (tests).
var last_catch: StringName = &""

var _kick: Enemy = null
var _target: Node2D = null
var _tip: Vector2 = Vector2.ZERO
var _end: Vector2 = Vector2.ZERO
var _left: float = 0.0
var _pull_from: Vector2 = Vector2.ZERO
var _pull_to: Vector2 = Vector2.ZERO


func activate(direction: Vector2) -> bool:
	var aim: Vector2 = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	var origin: Vector2 = _origin()
	_target = null
	last_catch = &""
	var best: float = RANGE + 1.0
	for node: Node in get_tree().get_nodes_in_group(RING_GROUP) + get_tree().get_nodes_in_group(HAUL_GROUP) + get_tree().get_nodes_in_group(&"enemies"):
		var candidate: Node2D = node as Node2D
		if candidate == null or (candidate is Enemy and (candidate as Enemy).is_dead()):
			continue
		var offset: Vector2 = _aim_point(candidate) - origin
		var along: float = offset.dot(aim)
		if along <= 0.0 or along > RANGE or absf(offset.cross(aim)) > CATCH_WIDTH or along >= best:
			continue
		best = along
		_target = candidate
	_end = origin + aim * (best if _target != null else RANGE)
	_tip = origin
	stage = Stage.THROW
	EventBus.sfx_requested.emit(&"chain_hook")
	return true


func is_busy() -> bool:
	return stage != Stage.IDLE


func move_factor() -> float:
	return 0.0


func cancel() -> void:
	if stage == Stage.PULL_SELF:
		player.release_skill_hold()
	stage = Stage.IDLE
	_target = null
	_kick = null
	clear_pass_through()
	queue_redraw()


func _end_self_pull() -> void:
	player.release_skill_hold()
	if _kick != null and is_instance_valid(_kick) and not _kick.is_dead():
		var effects: HitEffects = HitEffects.new()
		effects.crack = KICK_CRACK
		effects.trick = &"kick"
		CombatArea.hit(_kick.get_hurtbox(), KICK_DAMAGE, player.global_position, 190.0, player, effects)
		player.get_hurtbox().start_invulnerability(0.25, true)
		EventBus.sfx_requested.emit(&"hit_hammer")
		if Vfx.enabled():
			SkillFx.shockwave(player.get_parent(), _kick.global_position, 22.0)
	_kick = null
	clear_pass_through()
	stage = Stage.IDLE


func _tick(delta: float) -> void:
	if stage == Stage.IDLE:
		return
	queue_redraw()
	match stage:
		Stage.THROW:
			_tip = _tip.move_toward(_end, CHAIN_SPEED * delta)
			if _tip.distance_to(_end) <= 0.5:
				_on_chain_arrived()
		Stage.RETURN:
			_tip = _tip.move_toward(_origin(), CHAIN_SPEED * delta)
			if _tip.distance_to(_origin()) <= 1.0:
				stage = Stage.IDLE
		Stage.PULL_SELF:
			var step: Vector2 = _pull_to - player.global_position
			_left -= delta
			if step.length() <= PULL_SPEED * delta or _left <= 0.0:
				_end_self_pull()
			else:
				player.set_skill_velocity(step.normalized() * PULL_SPEED)
			_tip = _pull_to
		Stage.PULL_ENEMY:
			_left -= delta
			var enemy: Enemy = _target as Enemy
			if enemy == null or not is_instance_valid(enemy) or enemy.is_dead():
				stage = Stage.IDLE
				return
			var progress: float = clampf(1.0 - _left / (ENEMY_PULL_TIME * (1.6 if last_catch == &"torn" else 1.0)), 0.0, 1.0)
			enemy.global_position = _pull_from.lerp(_pull_to, progress)
			_tip = enemy.global_position
			if _left <= 0.0:
				enemy.reset_physics_interpolation()
				stage = Stage.IDLE


func _on_chain_arrived() -> void:
	if _target == null or not is_instance_valid(_target):
		stage = Stage.RETURN
		return
	var origin: Vector2 = player.global_position
	if _target.is_in_group(HAUL_GROUP):
		last_catch = &"haul"
		stage = Stage.RETURN
		if is_awakened():
			_target.call(&"haul", player.global_position)
		else:
			EventBus.sfx_requested.emit(&"skill_fail")
			EventBus.toast_requested.emit(tr(&"TOAST_CART_TOO_HEAVY"))
		return
	var enemy: Enemy = _target as Enemy
	if enemy == null:
		last_catch = &"ring"
		_start_self_pull(_target.global_position)
	elif is_branch(SkillLoadout.BRANCH_B):
		last_catch = &"heavy"
		_kick = enemy
		_start_self_pull(enemy.global_position - origin.direction_to(enemy.global_position) * STOP_SHORT)
	elif is_branch(SkillLoadout.BRANCH_A) and enemy.data.super_armor and not enemy.data is BossData:
		last_catch = &"torn"
		stage = Stage.PULL_ENEMY
		_left = ENEMY_PULL_TIME * 1.6
		_pull_from = enemy.global_position
		_pull_to = origin + origin.direction_to(enemy.global_position) * STOP_SHORT * 1.4
		var worth: float = enemy.crack.habits.factor(&"tear") if enemy.crack != null else 1.0
		enemy.stun(TEAR_STUN * worth, true)
		enemy.add_crack(TEAR_CRACK, &"tear")
	elif enemy.data.super_armor or enemy.data is BossData:
		last_catch = &"heavy"
		_start_self_pull(enemy.global_position - origin.direction_to(enemy.global_position) * STOP_SHORT)
	else:
		last_catch = &"light"
		stage = Stage.PULL_ENEMY
		_left = ENEMY_PULL_TIME
		_pull_from = enemy.global_position
		_pull_to = origin + origin.direction_to(enemy.global_position) * STOP_SHORT
		enemy.stun(ENEMY_PULL_STUN)
	EventBus.sfx_requested.emit(&"knife_return")
	if Vfx.enabled():
		SkillFx.sparks(player.get_parent(), _tip, origin - _tip, 8, 60.0)
		Vfx.flash_light(player.get_parent(), _tip, Vfx.METAL, 24.0, 1.0, 0.15)


func _start_self_pull(to: Vector2) -> void:
	pass_through(PASS_GROUPS)
	stage = Stage.PULL_SELF
	_pull_to = to
	_left = player.global_position.distance_to(to) / PULL_SPEED + 0.25
	player.hold_for_skill(_left)


## A target's aim point: rings at their centre, enemies at their body.
func _aim_point(node: Node2D) -> Vector2:
	return node.global_position + (Vector2(0, -6) if node is Enemy else Vector2.ZERO)


func _origin() -> Vector2:
	return player.global_position + Vector2(0, -8)


func _draw() -> void:
	if stage == Stage.IDLE:
		return
	if Vfx.enabled():
		# VFX batch V6: real links (alternating light/dark), a glinting hook.
		var from: Vector2 = to_local(_origin())
		var to: Vector2 = to_local(_tip)
		var links: int = maxi(int(from.distance_to(to) / 3.0), 1)
		for i: int in links:
			var at: Vector2 = from.lerp(to, (i + 0.5) / links).round()
			draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2) if i % 2 == 0 else Vector2(1, 1)), Vfx.METAL if i % 2 == 0 else Vfx.SLATE)
		draw_circle(to, 2.5, Vfx.glow(Vfx.METAL, 1.4))
		return
	draw_line(to_local(_origin()), to_local(_tip), CHAIN_COLOR, 1.0)
	draw_circle(to_local(_tip), 2.0, CHAIN_COLOR)
