class_name RoomBlast
extends Node2D
## C6.3: the Name-Scribe's great letter. For `delay` seconds the whole floor reddens from the
## scribe outwards while SAFE rounds glow with a bright rim around Maren; then everything but the
## rounds bursts for `damage`.

const SAFE: int = 4
const SAFE_RADIUS: float = 20.0
const SAFE_DISTANCE: float = 54.0
const REACH: float = 260.0
const FLASH: float = 0.3
const RIM: Color = Color("9fd67a")

var delay: float = 3.0
var damage: int = 2
var player: Node2D = null
## Centres of the safe rounds (global).
var safe_spots: Array[Vector2] = []

var _time: float = 0.0
var _done: bool = false


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING


## Centred on the scribe; the rounds lie on open floor around `around` (where Maren stands).
func spread_from(owner_node: Node2D, around: Vector2) -> void:
	global_position = owner_node.global_position
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = SAFE_RADIUS * 0.5
	for i: int in 12:
		if safe_spots.size() >= SAFE:
			break
		var at: Vector2 = around + Vector2.from_angle(TAU * float(i * 5 % 12) / 12.0) * SAFE_DISTANCE
		if SummonSpot.is_free(space, at, circle) and _apart(at):
			safe_spots.append(at)
	if safe_spots.is_empty():
		safe_spots.append(around)


func _apart(at: Vector2) -> bool:
	for spot: Vector2 in safe_spots:
		if spot.distance_to(at) < SAFE_RADIUS * 2.0:
			return false
	return true


func is_safe(at: Vector2) -> bool:
	for spot: Vector2 in safe_spots:
		if spot.distance_to(at) <= SAFE_RADIUS:
			return true
	return false


## The reading was broken: the letter goes out harmlessly.
func fade() -> void:
	_done = true
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _done:
		return
	if _time >= delay:
		_done = true
		EventBus.sfx_requested.emit(&"barrel_blast")
		Vfx.flash_light(get_parent(), global_position, Vfx.FIRE_ORANGE, REACH, 1.2, 0.4)
		if player != null and is_instance_valid(player) and not is_safe(player.global_position) and player.global_position.distance_to(global_position) <= REACH:
			(player.call(&"get_hurtbox") as HurtboxComponent).receive_hit(damage, global_position.direction_to(player.global_position) * 160.0, self)
		fade()


func _draw() -> void:
	var grown: float = clampf(_time / maxf(delay, 0.01), 0.0, 1.0)
	# Rings of the great letter run outwards; the red never hides the floor completely.
	draw_circle(Vector2.ZERO, REACH * grown, Color(1.0, 0.3, 0.15, 0.10 + 0.14 * grown))
	draw_arc(Vector2.ZERO, maxf(REACH * grown, 1.0), 0.0, TAU, 64, GroundMarker.LINE_COLOR, 2.0)
	if _time >= delay:
		draw_circle(Vector2.ZERO, REACH, Color(Vfx.FIRE_YELLOW, 0.35))
	for spot: Vector2 in safe_spots:
		var at: Vector2 = to_local(spot)
		draw_circle(at, SAFE_RADIUS, Color(RIM, 0.25))
		draw_arc(at, SAFE_RADIUS, 0.0, TAU, 32, RIM, 2.0)
		draw_arc(at, SAFE_RADIUS * (1.0 - fmod(_time, 1.0)) , 0.0, TAU, 24, Color(RIM, 0.6), 1.0)
