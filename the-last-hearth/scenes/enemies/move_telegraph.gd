class_name MoveTelegraph
extends Node2D
## Warning shape of the move being wound up (D1): the same shape the hit uses, filling up until it
## lands; red = a guard holds it, violet with crossed stripes = it does not. When it lands the shape
## flashes for a moment. Child of the enemy; drawn above effects.

const RED: Color = Color(1.0, 0.34, 0.16)
const VIOLET: Color = Color(1.0, 0.3, 0.85)
const LAND_TIME: float = 0.14
const SEGMENTS: int = 20

var move: EnemyMove = null
var aim: Vector2 = Vector2.RIGHT
var progress: float = 0.0
var _land_left: float = 0.0
## Where the "!" of the clearer warnings stands (px over the feet).
var _head: Vector2 = Vector2(0, -34)


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING


## The hit is measured in world pixels: an enemy drawn bigger (mini-bosses) must not stretch it.
func show_move(what: EnemyMove, direction: Vector2) -> void:
	scale = unscaled(get_parent() as Node2D)
	move = what
	if WarningPattern.on():
		var figure: Rect2 = FigureBounds.of(get_parent() as Node2D)
		_head = to_local(Vector2(figure.get_center().x, figure.position.y - 3.0))
	aim = direction
	progress = 0.0
	_land_left = 0.0
	queue_redraw()


func set_progress(value: float, direction: Vector2) -> void:
	progress = clampf(value, 0.0, 1.0)
	aim = direction
	queue_redraw()


func land() -> void:
	_land_left = LAND_TIME
	queue_redraw()


func clear() -> void:
	move = null
	_land_left = 0.0
	queue_redraw()


## Out with the warning; the short flash of a blow that has just landed may finish.
func clear_windup() -> void:
	if _land_left <= 0.0:
		clear()


## The scale that cancels the one of `owner_node`, for warnings drawn as its children.
static func unscaled(owner_node: Node2D) -> Vector2:
	if owner_node == null or owner_node.global_scale.x == 0.0 or owner_node.global_scale.y == 0.0:
		return Vector2.ONE
	return Vector2.ONE / owner_node.global_scale


func is_showing() -> bool:
	return move != null and move.shape != EnemyMove.Shape.NONE


func _physics_process(delta: float) -> void:
	if _land_left <= 0.0:
		return
	_land_left -= delta
	queue_redraw()
	if _land_left <= 0.0:
		move = null


func _draw() -> void:
	if move != null and _land_left <= 0.0:
		WarningPattern.mark(self, _head)
	if not is_showing():
		return
	var tone: Color = VIOLET if move.violet else RED
	if _land_left > 0.0:
		_fill(1.0, Color(tone.lightened(0.55), 0.75 * _land_left / LAND_TIME))
		return
	_fill(1.0, Color(tone, 0.14))
	_fill(progress, Color(tone, 0.24))
	_outline(Color(tone, 0.9))
	if move.shape != EnemyMove.Shape.RING:
		WarningPattern.polygon(self, _points(1.0), move.violet)
	elif WarningPattern.on():
		for i: int in 36:
			var way: Vector2 = Vector2.from_angle(TAU * i / 36.0)
			draw_line(way * move.spread, way.rotated(0.12) * move.size, WarningPattern.WHITE, 1.0)


func _points(scale_by: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	match move.shape:
		EnemyMove.Shape.CIRCLE, EnemyMove.Shape.RING:
			for i: int in SEGMENTS * 2:
				points.append(aim * move.ahead + Vector2.from_angle(TAU * i / (SEGMENTS * 2)) * move.size * scale_by)
		EnemyMove.Shape.ARC:
			points.append(Vector2.ZERO)
			for i: int in SEGMENTS + 1:
				points.append(aim.rotated(deg_to_rad(lerpf(-move.spread, move.spread, float(i) / SEGMENTS))) * move.size * scale_by)
		EnemyMove.Shape.LANE:
			var side: Vector2 = aim.orthogonal() * move.spread
			points = PackedVector2Array([side, aim * move.size * scale_by + side, aim * move.size * scale_by - side, -side])
	return points


func _fill(scale_by: float, color: Color) -> void:
	if scale_by <= 0.02 or color.a <= 0.0:
		return
	if move.shape == EnemyMove.Shape.RING:
		var wide: float = (move.size - move.spread) * scale_by
		draw_arc(Vector2.ZERO, move.spread + wide * 0.5, 0.0, TAU, SEGMENTS * 2, color, wide)
		return
	draw_colored_polygon(_points(scale_by), color)


func _outline(color: Color) -> void:
	var points: PackedVector2Array = _points(1.0)
	points.append(points[0])
	draw_polyline(points, color, 2.0 if move.violet else 1.0)
	if move.shape == EnemyMove.Shape.RING:
		draw_arc(Vector2.ZERO, move.spread, 0.0, TAU, SEGMENTS * 2, color, 1.0)
	if move.violet:
		# Another shape, not only another colour: a struck-out skull on the ground.
		AttackGlint.draw_skull(self, aim * (move.ahead if move.shape == EnemyMove.Shape.CIRCLE else move.size * 0.55), color)
