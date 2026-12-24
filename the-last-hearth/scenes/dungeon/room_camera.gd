class_name RoomCamera
extends Node
## D1: the camera stays on the room Maren is in (Mine: a room is one screen) and slides over quickly
## when she goes through a door. Rooms bigger than the screen follow her inside their walls.

signal room_changed(index: int)

const SLIDE_TIME: float = 0.25
## She must be this far inside the next room before the view leaves the old one (no flicker).
const STEP_IN: float = 6.0

var room: int = -1

var _level: RoomDungeon = null
var _from: Rect2 = Rect2()
var _to: Rect2 = Rect2()
var _slide: float = 1.0


func setup(level: RoomDungeon) -> void:
	name = "RoomCamera"
	_level = level


func is_sliding() -> bool:
	return _slide < 1.0


func _physics_process(delta: float) -> void:
	var player: Player = _level.get_player() as Player
	if player == null:
		return
	var index: int = _level.room_index_at(player.global_position)
	if index >= 0 and index != room and (room < 0 or _level.get_room_rect_global(index).grow(-STEP_IN).has_point(player.global_position)):
		_go_to(index, player)
	if _slide < 1.0:
		_slide = minf(_slide + delta / SLIDE_TIME, 1.0)
		var eased: float = 1.0 - pow(1.0 - _slide, 3.0)
		_apply(player, Rect2(_from.position.lerp(_to.position, eased), _from.size.lerp(_to.size, eased)))


func _go_to(index: int, player: Player) -> void:
	var first: bool = room < 0
	# A jump over the map (stairs, debug, the entrance) does not slide.
	var far: bool = not first and not _view_of(room, player).grow(40.0).intersects(_view_of(index, player))
	_from = _view_of(index if first or far else room, player)
	_to = _view_of(index, player)
	room = index
	if first or far:
		_slide = 1.0
		_apply(player, _to)
	else:
		_slide = 0.0
	room_changed.emit(index)


## The room, at least one screen big.
func _view_of(index: int, player: Player) -> Rect2:
	var rect: Rect2 = _level.get_room_rect_global(index)
	var view: Vector2 = player.get_viewport_rect().size
	var size: Vector2 = Vector2(maxf(rect.size.x, view.x), maxf(rect.size.y, view.y))
	return Rect2((rect.get_center() - size * 0.5).round(), size)


func _apply(player: Player, rect: Rect2) -> void:
	player.set_camera_limits(Rect2i(Vector2i(rect.position.round()), Vector2i(rect.size)))
