extends SkillAction
## "Cầu Than" (move slot): lay a strip of hot coal up to 4 tiles (64 px) toward the aim. Ash pits
## under it can be walked over for 6 s, then it cools and cracks; Maren still on a pit then drops
## back to the bridge start and loses 1 health. Values 🧪 (SKILLS.md §3 #3).

const LENGTH: float = 64.0
## C6.5 awakened: long enough for a wide pit (AshPit.min_bridge).
const AWAKENED_LENGTH: float = 96.0
const WIDTH: float = 12.0
const DURATION: float = 6.0
const FALL_DAMAGE: int = 1
const PIT_GROUP: StringName = &"ash_pit"
const HOT_COLOR: Color = Color(1.0, 0.45, 0.15, 0.85)
const COOL_COLOR: Color = Color(0.35, 0.25, 0.2, 0.85)
const EMBERS: int = 14

var time_left: float = 0.0
## Pits the current bridge covers (tests).
var covered: Array[SkillObstacle] = []

var _start: Vector2 = Vector2.ZERO
var _direction: Vector2 = Vector2.RIGHT


func activate(direction: Vector2) -> bool:
	_end_bridge(false)
	_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	_start = player.global_position
	for node: Node in get_tree().get_nodes_in_group(PIT_GROUP):
		var pit: SkillObstacle = node as SkillObstacle
		if pit != null and get_length() >= float(pit.get(&"min_bridge")) and _covers(pit.get_rect()):
			covered.append(pit)
			player.add_collision_exception_with(pit)
	time_left = DURATION
	EventBus.sfx_requested.emit(&"coal_bridge")
	queue_redraw()
	return true


func get_length() -> float:
	return AWAKENED_LENGTH if is_awakened() else LENGTH


func is_active() -> bool:
	return time_left > 0.0


func cancel() -> void:
	_end_bridge(false)


func _ready() -> void:
	Vfx.make_emissive(self)


func _tick(delta: float) -> void:
	if time_left <= 0.0:
		return
	time_left -= delta
	queue_redraw()
	if time_left <= 0.0:
		_end_bridge(true)


func _end_bridge(cracks: bool) -> void:
	var on_pit: bool = false
	for pit: SkillObstacle in covered:
		if is_instance_valid(pit):
			on_pit = on_pit or pit.get_rect().has_point(player.global_position)
			player.remove_collision_exception_with(pit)
	covered.clear()
	time_left = 0.0
	queue_redraw()
	if cracks:
		EventBus.sfx_requested.emit(&"ore_break")
		if on_pit and not player.is_dead():
			player.global_position = _start
			player.reset_physics_interpolation()
			player.get_health().take_damage(FALL_DAMAGE)


## True when the strip from _start along _direction overlaps `rect` (sampled every 4 px).
func _covers(rect: Rect2) -> bool:
	var grown: Rect2 = rect.grow(WIDTH * 0.5)
	var distance: float = 0.0
	while distance <= get_length():
		if grown.has_point(_start + _direction * distance):
			return true
		distance += 4.0
	return false


func _exit_tree() -> void:
	_end_bridge(false)
	super._exit_tree()


func _draw() -> void:
	if time_left <= 0.0:
		return
	var heat: float = clampf(time_left / 2.0, 0.0, 1.0)
	var color: Color = COOL_COLOR.lerp(HOT_COLOR, heat)
	draw_line(to_local(_start), to_local(_start + _direction * get_length()), color, WIDTH)
	if Vfx.enabled() and heat > 0.0:
		# VFX batch V6: glowing cracks and embers rising off the hot coal.
		var from: Vector2 = to_local(_start)
		var side: Vector2 = _direction.orthogonal()
		var t: float = Time.get_ticks_msec() / 1000.0
		for i: int in EMBERS:
			var along: float = fmod(i * 0.618, 1.0)
			var rise: float = fmod(t * 0.9 + i * 0.37, 1.0)
			var at: Vector2 = from + _direction * get_length() * along + side * (fmod(i * 0.41, 1.0) - 0.5) * WIDTH + Vector2(0, -10.0 * rise)
			draw_rect(Rect2(at.round(), Vector2.ONE), Color(Vfx.glow(Vfx.FIRE_YELLOW, 1.7), heat * (1.0 - rise)))
