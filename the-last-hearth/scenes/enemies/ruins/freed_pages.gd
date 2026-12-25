class_name FreedPages
extends Node2D
## D3: pages with a name on each, let go: they turn in the air and rise out of the room.

const LIFE: float = 3.4

var _pages: Array[Vector4] = []
var _age: float = 0.0
var _home: bool = false


static func rise(parent: Node, at: Vector2, count: int) -> FreedPages:
	var pages: FreedPages = FreedPages.new()
	parent.add_child(pages)
	pages.global_position = at
	for i: int in count:
		pages._pages.append(Vector4(randf_range(-30, 30), randf_range(0.0, 1.0), randf_range(26, 62), randf() * TAU))
	return pages


## The other way round: pages come down out of the dark and end on `board` (the Name Wall).
static func settle(board: Node2D, count: int) -> FreedPages:
	var pages: FreedPages = rise(board, board.global_position, count)
	pages._home = true
	return pages


func _ready() -> void:
	add_to_group(&"freed_pages")
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_FX


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for sheet: Vector4 in _pages:
		var t: float = _age - sheet.y
		if _home:
			t = LIFE - 1.0 - t  # the same flight, played towards the board
		if t < 0.0 or t > LIFE:
			continue
		var at: Vector2 = Vector2(sheet.x * (0.3 + t * 0.6) + sin(t * 2.6 + sheet.w) * 9.0, t * sheet.z * (1.2 if _home else -1.0))
		var turn: float = cos(t * 5.0 + sheet.w)
		var there: float = clampf(1.0 - t / (LIFE - 1.0), 0.0, 1.0)
		draw_set_transform(at, sin(t * 2.0 + sheet.w) * 0.4, Vector2(maxf(absf(turn), 0.15), 1.0))
		draw_rect(Rect2(-4, -5, 8, 10), Color(Vfx.glow(Vfx.MEMORY, 1.2 + 0.5 * absf(turn)), there))
		draw_line(Vector2(-2, -2), Vector2(2, -2), Color(Vfx.EMBER_RED, there), 1.0)
		draw_line(Vector2(-2, 1), Vector2(1, 1), Color(Vfx.EMBER_RED, there * 0.7), 1.0)
