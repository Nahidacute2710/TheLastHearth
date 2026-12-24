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

## C6.5 awakened: a second press this soon after the first dash dashes again, free. Only then can
## she cross a wide chasm (group WIDE_GROUP); stopping over it puts her back where she started.
const CHAIN_WINDOW: float = 0.4
const WIDE_GROUP: StringName = &"wide_chasm"

var _left: float = 0.0
var _chain_left: float = 0.0
var _start: Vector2 = Vector2.ZERO
var _hover: Vector2 = Vector2.INF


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
	EventBus.sfx_requested.emit(&"ash_step")
	return true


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
