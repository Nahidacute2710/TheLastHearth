extends SkillAction
## "Bước Tro" (move slot): Maren turns to ash and dashes 56 px the way she moves (or aims), through
## thin ash veils (group `ash_veil`) and enemies, invulnerable for 0.2 s. Values 🧪.

const DISTANCE: float = 56.0
const DURATION: float = 0.14
const INVULNERABILITY: float = 0.2
## Veils stay passable a little after the dash so Maren is never left inside one.
const VEIL_GRACE: float = 0.12
const VEIL_GROUP: StringName = &"ash_veil"
const AFTERIMAGES: int = 4
## D1 branches 🧪.
const BURST_RADIUS: float = 32.0
const BURST_CRACK: float = 25.0
const CUT_WIDTH: float = 10.0
const CUT_DAMAGE: int = 2
const CUT_CRACK: float = 8.0

## C6.5 awakened: a second press this soon after the first dash dashes again, free. Only then can
## she cross a wide chasm (group WIDE_GROUP); stopping over it puts her back where she started.
const CHAIN_WINDOW: float = 0.4
const WIDE_GROUP: StringName = &"wide_chasm"

var _left: float = 0.0
var _chain_left: float = 0.0
var _start: Vector2 = Vector2.ZERO
var _hover: Vector2 = Vector2.INF


func get_cooldown_time() -> float:
	return skill.cooldown * (0.5 if is_branch(SkillLoadout.BRANCH_B) else 1.0)


func activate(direction: Vector2) -> bool:
	_start = player.global_position
	_hover = Vector2.INF
	if not _dash(direction):
		return false
	if is_awakened():
		_chain_left = DURATION + CHAIN_WINDOW
		_left = _chain_left
	return true


func can_chain() -> bool:
	return _chain_left > 0.0


func chain(direction: Vector2) -> bool:
	_chain_left = 0.0
	return _dash(direction)


func _dash(direction: Vector2) -> bool:
	var from: Vector2 = player.global_position
	if not player.skill_dash(direction, DISTANCE, DURATION, INVULNERABILITY):
		return false
	# VFX batch V6: ash afterimages along the dash, puffs of ash where she leaves and lands.
	var along: Vector2 = direction.normalized() if direction != Vector2.ZERO else Vector2.DOWN
	SkillFx.afterimages(player, from, from + along * DISTANCE, AFTERIMAGES)
	var groups: Array[StringName] = [VEIL_GROUP]
	if is_awakened():
		groups.append(WIDE_GROUP)
	pass_through(groups)
	_left = DURATION + VEIL_GRACE
	if is_branch(SkillLoadout.BRANCH_A):
		_burst_behind(from)
	elif is_branch(SkillLoadout.BRANCH_B):
		_cut_through(from, from + along * DISTANCE)
	EventBus.sfx_requested.emit(&"ash_step")
	EventBus.ash_stepped.emit(along)
	return true


## "Tro Nổ": the ash she leaves bursts.
func _burst_behind(at: Vector2) -> void:
	var effects: HitEffects = HitEffects.new()
	effects.crack = BURST_CRACK
	effects.trick = &"ash_burst"
	var level: Node2D = SceneRouter.get_current_level()
	CombatArea.blast(level, at, BURST_RADIUS, 1, 120.0, player, effects)
	if Vfx.enabled():
		SkillFx.ash_puff(level, at, BURST_RADIUS, 26)
		SkillFx.shockwave(level, at, BURST_RADIUS)
		Vfx.flash_light(level, at, Vfx.HOLLOW_GLOW, 60.0, 0.9, 0.3)


## "Xuyên Tim": whoever she passes through is cut.
func _cut_through(from: Vector2, to: Vector2) -> void:
	var effects: HitEffects = HitEffects.new()
	effects.crack = CUT_CRACK
	effects.trick = &"ash_cut"
	for enemy: Enemy in enemies_near(get_tree(), (from + to) * 0.5, DISTANCE):
		var body: Vector2 = enemy.global_position
		if Geometry2D.get_closest_point_to_segment(body, from, to).distance_to(body) <= CUT_WIDTH + enemy.get_body_radius():
			CombatArea.hit(enemy.get_hurtbox(), CUT_DAMAGE, from, 0.0, player, effects)
			if Vfx.enabled():
				SkillFx.sparks(player.get_parent(), body + Vector2(0, -12), to - from, 10, 30.0)


func cancel() -> void:
	_restore()


func _tick(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_chain_left = maxf(_chain_left - delta, 0.0)
	if _chain_left > 0.0 and _chain_left <= CHAIN_WINDOW and _over_wide_chasm():
		# Between the two dashes she hangs in the ash; walking on would cross with one dash.
		if _hover == Vector2.INF:
			_hover = player.global_position
		player.global_position = _hover
	if _left <= 0.0:
		_restore()


func _restore() -> void:
	_left = 0.0
	_chain_left = 0.0
	if not is_inside_tree():
		return
	if is_instance_valid(player) and not player.is_dead() and _over_wide_chasm():
		player.global_position = _start
		player.reset_physics_interpolation()
		EventBus.sfx_requested.emit(&"skill_fail")
	clear_pass_through()


func _over_wide_chasm() -> bool:
	for node: Node in get_tree().get_nodes_in_group(WIDE_GROUP):
		if (node as SkillObstacle).get_rect().grow(2.0).has_point(player.global_position):
			return true
	return false
