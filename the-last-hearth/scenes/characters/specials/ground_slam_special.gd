extends WeaponSpecial
## Smith's Hammer special "Nện Đất" (D2, COMBAT_V2.md §8.5): hold to gather, release: the floor splits
## and a crack runs straight ahead, coal bursting out of it; the longer the hold, the farther and the
## hotter. Hits do not interrupt her. Branches: furnace_hammer leaves the crack burning, ringing_hammer
## sends the crack a second time, weaker. Values 🧪.

const LEVEL_TIMES: PackedFloat32Array = [0.28, 0.7, 1.15]
const AUTO_RELEASE: float = 1.8
const LENGTHS: PackedFloat32Array = [70.0, 110.0, 150.0]
const DAMAGES: PackedInt32Array = [4, 6, 8]
const HALF_WIDTHS: PackedFloat32Array = [11.0, 13.0, 16.0]
const BURNS: PackedFloat32Array = [0.0, 1.5, 3.0]
const SLAM_TIME: float = 0.12
const RECOVERY: float = 0.38
const KNOCKBACK: float = 190.0
const CHARGE_MOVE_FACTOR: float = 0.3
const LINE_COLOR: Color = Color(1.0, 0.7, 0.4)
const SHAKE: float = 1.0

enum Stage { IDLE, CHARGE, SLAM, RECOVERY }

var stage: Stage = Stage.IDLE
## 0..2, what the last slam was.
var last_level: int = 0
var last_line: CrackLine = null

var _time: float = 0.0
var _released: bool = false


func press(_direction: Vector2) -> bool:
	if stage != Stage.IDLE or cooldown_left > 0.0:
		return false
	stage = Stage.CHARGE
	_time = 0.0
	_released = false
	EventBus.sfx_requested.emit(&"ground_slam_windup")
	queue_redraw()
	return true


func release() -> void:
	_released = true


func level() -> int:
	var reached: int = 0
	for i: int in LEVEL_TIMES.size():
		if _time >= LEVEL_TIMES[i]:
			reached = i
	return reached


func is_busy() -> bool:
	return stage != Stage.IDLE


func is_uninterruptible() -> bool:
	return stage == Stage.CHARGE or stage == Stage.SLAM


func move_factor() -> float:
	return CHARGE_MOVE_FACTOR if stage == Stage.CHARGE else (0.0 if stage != Stage.IDLE else 1.0)


func cancel() -> void:
	stage = Stage.IDLE
	queue_redraw()


func art_move() -> StringName:
	match stage:
		Stage.CHARGE:
			return StringName("charge%d" % (level() + 1))
		Stage.SLAM, Stage.RECOVERY:
			return &"special"
	return &""


func art_progress() -> float:
	match stage:
		Stage.SLAM:
			return lerpf(2.0 / 7.0, 4.0 / 7.0, clampf(_time / SLAM_TIME, 0.0, 0.99))
		Stage.RECOVERY:
			return lerpf(4.0 / 7.0, 1.0, clampf(_time / RECOVERY, 0.0, 0.99))
	return -1.0


func _tick(delta: float) -> void:
	if stage == Stage.IDLE:
		return
	var before: int = level()
	_time += delta
	queue_redraw()
	match stage:
		Stage.CHARGE:
			attack.rotation = attack._aim_direction().angle()
			if level() > before:
				EventBus.sfx_requested.emit(&"charge_up")
			if (_released and _time >= LEVEL_TIMES[0]) or _time >= AUTO_RELEASE:
				_slam()
		Stage.SLAM:
			if _time >= SLAM_TIME:
				stage = Stage.RECOVERY
				_time = 0.0
		Stage.RECOVERY:
			if _time >= RECOVERY:
				stage = Stage.IDLE


func _slam() -> void:
	last_level = level()
	stage = Stage.SLAM
	_time = 0.0
	cooldown_left = weapon.special_cooldown
	EventBus.sfx_requested.emit(&"ground_slam")
	EventBus.screen_shake_requested.emit(SHAKE * (0.5 + 0.25 * last_level))
	Vfx.heavy_hit_sound()
	shoot_down_projectiles(global_position, 30.0)
	last_line = _run(1.0, 0.0)
	if weapon.branch == &"ringing_hammer":
		_run(0.5, PlayerAttack.AFTERSHOCK_DELAY)
	if GameState.blessings.leaves_hot_ring():
		BlessingZone.spawn(attack.global_position + Vector2.RIGHT.rotated(attack.rotation) * 20.0, 32.0, 2.0, 1, 0.0, attack.owner as Node2D)


func _run(share: float, delay: float) -> CrackLine:
	var world: Node = SceneRouter.get_current_level()
	if world == null:
		return null
	var line: CrackLine = CrackLine.new()
	line.special = self
	line.direction = Vector2.RIGHT.rotated(attack.rotation)
	line.length = LENGTHS[last_level]
	line.half_width = HALF_WIDTHS[last_level]
	line.damage = maxi(roundi((DAMAGES[last_level] + weapon.damage - 4 + GameState.get_food_damage_bonus()) * share), 1)
	line.burn = BURNS[last_level]
	line.fires = weapon.branch == &"furnace_hammer"
	line.delay = delay
	world.add_child(line)
	line.global_position = attack.global_position + Vector2(0, 6)
	return line


## The path the crack will take, longer as she gathers (in the pivot's turned space).
func _draw() -> void:
	if stage != Stage.CHARGE:
		return
	var now: int = level()
	var reach: float = LENGTHS[now]
	var wide: float = HALF_WIDTHS[now]
	draw_rect(Rect2(0, -wide, reach, wide * 2.0), Color(LINE_COLOR, 0.1))
	for i: int in int(reach / 12.0):
		draw_line(Vector2(i * 12.0, 0), Vector2(i * 12.0 + 7.0, sin(i * 2.0 + _time * 14.0) * 2.0), Color(LINE_COLOR, 0.75), 1.0)
	for i: int in now + 1:
		draw_circle(Vector2(-6.0, -4.0 + i * 4.0), 1.5, Color(1.0, 0.85, 0.5))
