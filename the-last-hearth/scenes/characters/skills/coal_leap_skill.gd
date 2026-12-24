extends SkillAction
## "Bật Than" (D1): Maren leaps to where she aims (at most RANGE), untouchable in the air and over
## enemies' heads, and lands in a burst of coal.
## A "Nhún Đôi": press again on landing for a second, free leap. B "Miệng Lò": the ground burns.

const RANGE: float = 92.0
const AIR_TIME: float = 0.4
const HEIGHT: float = 26.0
const RADIUS: float = 34.0
const DAMAGE: int = 3
const CRACK: float = 14.0
const CHAIN_WINDOW: float = 0.45

var landings: int = 0

var _air_left: float = 0.0
var _chain_left: float = 0.0
var _chained: bool = false


func activate(direction: Vector2) -> bool:
	_chained = false
	return _leap(direction)


func is_busy() -> bool:
	return _air_left > 0.0


func can_chain() -> bool:
	return _chain_left > 0.0


func chain(direction: Vector2) -> bool:
	_chain_left = 0.0
	_chained = true
	return _leap(direction)


func cancel() -> void:
	_air_left = 0.0
	_chain_left = 0.0
	player.set_lift(0.0)
	clear_pass_through()


func _leap(direction: Vector2) -> bool:
	var to: Vector2 = direction if direction.length() > 1.0 else direction.normalized() * RANGE
	var distance: float = clampf(to.length(), 24.0, RANGE)
	if not player.skill_dash(to.normalized(), distance, AIR_TIME, AIR_TIME + 0.12):
		return false
	pass_through([&"enemies"])
	_air_left = AIR_TIME
	EventBus.sfx_requested.emit(&"ash_step")
	if Vfx.enabled():
		SkillFx.sparks(player.get_parent(), player.global_position, Vector2.UP, 12, 120.0)
		SkillFx.smoke(player.get_parent(), player.global_position, 14.0)
	return true


func _tick(delta: float) -> void:
	_chain_left = maxf(_chain_left - delta, 0.0)
	if _air_left <= 0.0:
		return
	_air_left -= delta
	player.set_lift(HEIGHT * sin(PI * clampf(1.0 - _air_left / AIR_TIME, 0.0, 1.0)))
	queue_redraw()
	if _air_left <= 0.0:
		_land()


func _land() -> void:
	_air_left = 0.0
	player.set_lift(0.0)
	clear_pass_through()
	landings += 1
	var effects: HitEffects = HitEffects.new()
	effects.crack = CRACK
	effects.trick = &"coal_leap"
	var level: Node2D = SceneRouter.get_current_level()
	Reactions.explode(level, player.global_position, RADIUS, DAMAGE, 150.0, player, effects)
	if is_branch(SkillLoadout.BRANCH_A) and not _chained:
		_chain_left = CHAIN_WINDOW
	elif is_branch(SkillLoadout.BRANCH_B):
		FirePatch.spawn(level, player.global_position, 26.0, 4.0)


## Her shadow on the ground while she is up.
func _draw() -> void:
	if _air_left > 0.0:
		draw_circle(Vector2(0, -1), 6.0, Color(0, 0, 0, 0.4))
