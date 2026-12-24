class_name ShiftBoard
extends Node2D
## The shift board on the wall of the Foreman's room (D1): four plates, the running shift lit, and
## the bell under it. It also draws the rails across the room and dims the lamps in the evening.

const PLATES: int = 4
const PLATE: Vector2 = Vector2(17, 17)
const BOARD: Vector2 = Vector2(80, 25)
const DARK: Color = Color(0.02, 0.03, 0.09, 0.42)

var arena: Rect2 = Rect2()
var rails: Array[float] = []
## 0 morning, 1 noon, 2 evening, 3 midnight; -1 = before the first bell.
var shift: int = -1
var ring_left: float = 0.0

var _dim: DimLight = null
var _floor: RailFloor = null


func _ready() -> void:
	z_index = 0
	_floor = RailFloor.new()
	_floor.board = self
	add_child(_floor)
	_dim = DimLight.new()
	_dim.board = self
	add_child(_dim)


func set_shift(value: int) -> void:
	shift = value
	ring_left = 1.2
	queue_redraw()


func _process(delta: float) -> void:
	if ring_left > 0.0:
		ring_left = maxf(ring_left - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	var from: Vector2 = Vector2(-BOARD.x * 0.5, -BOARD.y)
	draw_rect(Rect2(from - Vector2(2, 2), BOARD + Vector2(4, 4)), Vfx.ASH_BLACK)
	draw_rect(Rect2(from, BOARD), Color("5a3626"))
	draw_rect(Rect2(from, Vector2(BOARD.x, 2)), Color("8a5a3b"))
	for i: int in PLATES:
		var at: Vector2 = from + Vector2(4.0 + i * (PLATE.x + 1.6), 4.0)
		var on: bool = i == shift
		draw_rect(Rect2(at, PLATE), Vfx.STONE_COLD if not on else Color("a9432a"))
		draw_rect(Rect2(at, PLATE), Vfx.ASH_BLACK if not on else Vfx.GOLD, false, 1.0)
		_draw_sign(i, at + PLATE * 0.5, Vfx.glow(Vfx.GOLD, 1.5) if on and Vfx.enabled() else (Vfx.GOLD if on else Vfx.SLATE))
	# The bell swings while it rings.
	var swing: float = sin(ring_left * 28.0) * 3.0 * ring_left
	var bell: Vector2 = Vector2(swing, 7.0)
	draw_line(Vector2(0, 0), bell, Vfx.METAL, 1.0)
	draw_colored_polygon(PackedVector2Array([bell + Vector2(-2, 0), bell + Vector2(2, 0), bell + Vector2(4, 6), bell + Vector2(-4, 6)]), Color("c98e5a"))
	draw_rect(Rect2(bell + Vector2(-5, 6), Vector2(10, 1)), Color("8a5a3b"))
	if ring_left > 0.0:
		draw_arc(bell + Vector2(0, 4), 8.0 + (1.2 - ring_left) * 60.0, 0.0, TAU, 32, Color(Vfx.GOLD, ring_left * 0.6), 1.0)


func _draw_sign(which: int, at: Vector2, ink: Color) -> void:
	match which:
		0:  # sun coming up
			draw_arc(at + Vector2(0, 3), 4.0, PI, TAU, 10, ink, 2.0)
			draw_line(at + Vector2(-6, 4), at + Vector2(6, 4), ink, 1.0)
			for a: float in [-2.4, -1.57, -0.75]:
				draw_line(at + Vector2(0, 3) + Vector2.from_angle(a) * 6.0, at + Vector2(0, 3) + Vector2.from_angle(a) * 8.0, ink, 1.0)
		1:  # high sun
			draw_circle(at, 3.0, ink)
			for i: int in 8:
				draw_line(at + Vector2.from_angle(i * PI / 4.0) * 5.0, at + Vector2.from_angle(i * PI / 4.0) * 7.0, ink, 1.0)
		2:  # moon
			draw_circle(at, 5.0, ink)
			draw_circle(at + Vector2(3, -1), 4.5, Vfx.STONE_COLD if shift != 2 else Color("a9432a"))
		3:  # the roof falling in
			draw_line(at + Vector2(-6, -5), at + Vector2(6, -5), ink, 2.0)
			for spot: Vector2 in [Vector2(-4, -1), Vector2(1, 2), Vector2(4, -1), Vector2(-2, 5)]:
				draw_rect(Rect2(at + spot, Vector2(3, 2)), ink)


## Two rails along each lane, on the floor.
class RailFloor:
	extends Node2D

	var board: ShiftBoard = null

	func _ready() -> void:
		z_as_relative = false
		z_index = Vfx.Z_GROUND

	func _draw() -> void:
		var left: float = board.arena.position.x - board.global_position.x
		var right: float = board.arena.end.x - board.global_position.x
		for lane: float in board.rails:
			var y: float = lane - board.global_position.y
			var x: float = left + 4.0
			while x < right:
				draw_rect(Rect2(x, y - 9.0, 4.0, 18.0), Color("33201a"))
				draw_rect(Rect2(x, y - 9.0, 1.0, 18.0), Color("5a3626"))
				x += 13.0
			for side: float in [-6.0, 5.0]:
				draw_rect(Rect2(left, y + side, right - left, 2.0), Vfx.ASH_BLACK)
				draw_rect(Rect2(left, y + side, right - left, 1.0), Vfx.SLATE)


## The lamps go down for the evening shift: under the warnings, over the bodies.
class DimLight:
	extends Node2D

	var board: ShiftBoard = null
	var amount: float = 0.0

	func _ready() -> void:
		z_as_relative = false
		z_index = 3

	func _process(delta: float) -> void:
		var goal: float = 1.0 if board.shift == 2 else 0.0
		if amount != goal:
			amount = move_toward(amount, goal, delta * 1.5)
			queue_redraw()

	func _draw() -> void:
		if amount > 0.0:
			var room: Rect2 = board.arena.grow(40.0)
			draw_rect(Rect2(room.position - board.global_position, room.size), Color(DARK, DARK.a * amount))
