extends SkillAction
## "Tiếng Gọi" (D1): Maren calls the roll. Attacks within RADIUS break off, the Hollow hesitate.
## A Hollow already cracked past REMEMBER_AT shatters at once ("Nhớ Ra").
## A "Gọi Đích Danh": one Hollow, deep crack. B "Cả Ca Nghe": the whole room, they back away.

const RADIUS: float = 80.0
const WIDE_RADIUS: float = 220.0
const NAMED_RANGE: float = 150.0
const HESITATE: float = 1.2
const NAMED_HESITATE: float = 2.0
const NAMED_CRACK: float = 35.0
const FLEE_TIME: float = 1.6
const REMEMBER_AT: float = 0.6
const BIG_CRACK: float = 15.0
const TRICK: StringName = &"calling"

var _wave_left: float = 0.0
var _wave_radius: float = 0.0
var _wave_at: Vector2 = Vector2.ZERO


func activate(_direction: Vector2) -> bool:
	var reach: float = WIDE_RADIUS if is_branch(SkillLoadout.BRANCH_B) else RADIUS
	var heard: Array[Enemy] = enemies_near(get_tree(), player.global_position, reach)
	if is_branch(SkillLoadout.BRANCH_A):
		reach = NAMED_RANGE
		var one: Enemy = nearest_to_aim(NAMED_RANGE, func(enemy: Enemy) -> bool: return enemy.data.hollow)
		heard.clear()
		if one != null:
			heard.append(one)
	for enemy: Enemy in heard:
		_call(enemy)
	_wave_left = 0.5
	_wave_radius = reach
	_wave_at = player.global_position
	EventBus.sfx_requested.emit(&"name_whisper")
	WorldText.over(player, tr(StringName("CALLING_SHOUT_%d" % randi_range(1, 3))), Enemy.MEMORY_COLOR, 0.9)
	return true


func _call(enemy: Enemy) -> void:
	if enemy.is_shattered():
		return
	var big: bool = enemy.data is BossData or enemy.data is MiniBossData
	var worth: float = enemy.crack.habits.record(TRICK) if enemy.crack != null else 1.0
	if enemy.data.hollow and enemy.crack != null and enemy.crack.can_crack() and enemy.crack.ratio() >= REMEMBER_AT and worth > 0.0:
		if not big:
			Reactions.happened(Reactions.REMEMBER, enemy.global_position)
			enemy.add_crack(enemy.crack.capacity)
			return
		if enemy.crack.ratio() >= 0.8:
			Reactions.happened(Reactions.REMEMBER, enemy.global_position)
			enemy.add_crack(enemy.crack.capacity * 0.3 * worth)
			return
	if big:
		# A boss only loses the attack it was winding up, and only while the call is new to it.
		if worth >= 0.6:
			enemy.interrupt_attack(0.5)
		enemy.add_crack(BIG_CRACK * worth)
		return
	enemy.interrupt_attack(0.35)
	if not enemy.data.hollow:
		return
	if is_branch(SkillLoadout.BRANCH_A):
		enemy.stun(NAMED_HESITATE, true)
		enemy.add_crack(NAMED_CRACK)
	elif is_branch(SkillLoadout.BRANCH_B):
		enemy.flee(player.global_position, FLEE_TIME)
	else:
		enemy.stun(HESITATE)


func _tick(delta: float) -> void:
	if _wave_left > 0.0:
		_wave_left -= delta
		queue_redraw()


func _draw() -> void:
	if _wave_left <= 0.0:
		return
	var t: float = 1.0 - _wave_left / 0.5
	for i: int in 3:
		var ring: float = _wave_radius * clampf(t * 1.3 - i * 0.14, 0.0, 1.0)
		if ring > 2.0:
			draw_arc(to_local(_wave_at) + Vector2(0, -12), ring, 0.0, TAU, 48, Color(Enemy.MEMORY_COLOR, (1.0 - t) * (0.9 - i * 0.25)), 2.0 - i * 0.5)
