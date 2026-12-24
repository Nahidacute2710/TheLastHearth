class_name FightCamera
extends Node
## A9: child of the player's Camera2D. Keeps figures out from under the bars:
## - while the boss bar, the hint banner or Maren's band shows, the camera may look that much past
##   the edge of the map, so nobody standing at a wall is covered;
## - during a boss fight it slides up or down (never past Maren) so the whole boss, head included,
##   and Maren are both between the bars.
## Moves the camera's local position only (ScreenShake owns its offset); aim and physics are untouched.

## Enemies that own the boss bar are in this group while the fight is on.
const BOSS_GROUP: StringName = &"framed_boss"
## Room for a line of text over the boss's head.
const HEAD_ROOM: float = 38.0
const FEET_ROOM: float = 8.0
const SLIDE_SPEED: float = 160.0
const LIMIT_SPEED: float = 90.0
## What lies past the edge of a map: the dark, not the engine's grey.
const BEYOND: Color = Color("0b0a10")

var _camera: Camera2D = null
var _limits: Rect2i = Rect2i()
var _extra_top: float = 0.0
var _extra_bottom: float = 0.0
## Tallest head seen per boss, so frames of an animation do not make the camera bob.
var _heights: Dictionary[int, float] = {}


func _ready() -> void:
	name = "FightCamera"
	RenderingServer.set_default_clear_color(BEYOND)
	_camera = get_parent() as Camera2D
	if _camera == null:
		push_error("FightCamera must be a child of a Camera2D")


func set_limits(rect: Rect2i) -> void:
	_limits = rect
	_apply_limits()


func _physics_process(delta: float) -> void:
	if _camera == null or _limits.size == Vector2i.ZERO:
		return
	var top: float = ScreenInsets.top(get_tree())
	var bottom: float = ScreenInsets.bottom(get_tree())
	# D1: a room that is one screen never moves: its top and bottom rows are rock, under the bars.
	var still: bool = Vector2(_limits.size).is_equal_approx(_camera.get_viewport_rect().size)
	_extra_top = move_toward(_extra_top, 0.0 if still else top, LIMIT_SPEED * delta)
	_extra_bottom = move_toward(_extra_bottom, 0.0 if still else bottom, LIMIT_SPEED * delta)
	_apply_limits()
	_camera.position.y = move_toward(_camera.position.y, roundf(wanted_shift(top, bottom)), SLIDE_SPEED * delta)


## Vertical slide (px) that frames every engaged boss between the bars, Maren first.
func wanted_shift(top: float, bottom: float) -> float:
	var maren: Node2D = _camera.get_parent() as Node2D
	var half: float = _camera.get_viewport_rect().size.y * 0.5
	var y: float = maren.global_position.y
	var center: float = y
	for node: Node in get_tree().get_nodes_in_group(BOSS_GROUP):
		var boss: Node2D = node as Node2D
		if boss == null or not boss.is_visible_in_tree():
			continue
		var head: float = boss.global_position.y - _height_of(boss)
		center = maxf(center, boss.global_position.y + FEET_ROOM - half + bottom)
		center = minf(center, head - top - HEAD_ROOM + half)
	# Maren never leaves the free part of the screen.
	center = clampf(center, y + FEET_ROOM - half + bottom, y - FigureBounds.FALLBACK_SIZE.y - 10.0 - top + half)
	return center - y


func _height_of(boss: Node2D) -> float:
	var id: int = boss.get_instance_id()
	var now: float = clampf(boss.global_position.y - FigureBounds.of(boss).position.y, 0.0, 110.0)
	_heights[id] = maxf(_heights.get(id, 0.0), now)
	return _heights[id]


func _apply_limits() -> void:
	_camera.limit_left = _limits.position.x
	_camera.limit_right = _limits.end.x
	_camera.limit_top = _limits.position.y - roundi(_extra_top)
	_camera.limit_bottom = _limits.end.y + roundi(_extra_bottom)
