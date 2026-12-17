class_name FireRing
extends Node2D
## C5.2: the Ash Antler's burning-forest ring (phase 3 loop). A thin band of fire spreads from where
## it stomped out to `max_radius`, a pale warning band running just ahead of it. When the band
## reaches Maren: a dodge roll through it (her hurtbox is invulnerable) or standing on an island
## (near a lit lantern, `islands`) lets it pass (`ended(false)`); otherwise it burns her for
## `damage` (`ended(true)`). Gaps show around the islands so the safe spots can be seen.

signal ended(hit: bool)

const FIRE: Color = Color(1.0, 0.45, 0.1, 0.9)
const WARN: Color = Color(1.0, 0.8, 0.4, 0.35)
const WARN_AHEAD: float = 16.0
const SEGMENTS: int = 64

var player: Node2D = null
var attacker: Node2D = null
var speed: float = 70.0
var band: float = 10.0
var damage: int = 1
var max_radius: float = 220.0
var island_radius: float = 24.0
## Global centres of the islands (lit lanterns), read each frame from `island_source`.
var island_source: Callable = Callable()
var radius: float = 12.0

var _done: bool = false


func _ready() -> void:
	z_index = AshFog.ABOVE_FOG_Z
	EventBus.sfx_requested.emit(&"antler_ring")


func is_done() -> bool:
	return _done


func get_islands() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if island_source.is_valid():
		out.assign(island_source.call())
	return out


func is_on_island(point: Vector2) -> bool:
	for island: Vector2 in get_islands():
		if point.distance_to(island) <= island_radius:
			return true
	return false


func _physics_process(delta: float) -> void:
	if _done:
		return
	radius += speed * delta
	queue_redraw()
	if player == null or not is_instance_valid(player):
		_finish(false)
		return
	var gap: float = absf(global_position.distance_to(player.global_position) - radius)
	if gap <= band * 0.5:
		_reach_player()
	elif radius - band > global_position.distance_to(player.global_position):
		# Already behind her (she was inside the island or jumped through between frames).
		_finish(false)
	elif radius >= max_radius:
		_finish(false)


func _reach_player() -> void:
	if is_on_island(player.global_position):
		return
	var hurtbox: HurtboxComponent = player.call(&"get_hurtbox") as HurtboxComponent if player.has_method(&"get_hurtbox") else null
	if hurtbox == null or hurtbox.is_invulnerable():
		return
	var away: Vector2 = global_position.direction_to(player.global_position)
	if hurtbox.receive_hit(damage, away * 120.0, attacker if attacker != null and is_instance_valid(attacker) else self):
		_finish(true)


func _finish(hit: bool) -> void:
	_done = true
	ended.emit(hit)
	queue_free()


func _draw() -> void:
	var islands: Array[Vector2] = get_islands()
	_draw_band(radius + WARN_AHEAD, WARN, 2.0, islands)
	_draw_band(radius, FIRE, band * 0.6, islands)
	for island: Vector2 in islands:
		draw_arc(to_local(island), island_radius, 0.0, TAU, 20, Color(1.0, 0.9, 0.5, 0.5), 1.0)


## The band as short arcs, skipping the parts that cross an island.
func _draw_band(at_radius: float, color: Color, width: float, islands: Array[Vector2]) -> void:
	if at_radius <= 0.0:
		return
	for i: int in SEGMENTS:
		var a: float = TAU * float(i) / SEGMENTS
		var b: float = TAU * float(i + 1) / SEGMENTS
		var mid: Vector2 = global_position + Vector2.from_angle((a + b) * 0.5) * at_radius
		var blocked: bool = false
		for island: Vector2 in islands:
			if mid.distance_to(island) <= island_radius:
				blocked = true
				break
		if not blocked:
			draw_arc(Vector2.ZERO, at_radius, a, b, 2, color, width)
