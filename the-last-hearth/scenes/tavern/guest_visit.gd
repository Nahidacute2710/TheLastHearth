class_name GuestVisit
extends Node
## D7: how a guest shows in the hall: comes in by the front door, goes to the seat round everybody
## else, sits down, waits, chats with the neighbours. Child of the Customer (or of who came along).
## Only the way to the seat is new: the visit itself (gold, orders, who comes) is the Customer's.
## The whole node walks, E included, so a guest can be served before sitting down.

const SPEED: float = 62.0
const FIRST_AFTER: float = 0.5
const NEXT_AFTER: float = 1.3
const FADE_REACH: float = 14.0
const CHAT_EVERY: Vector2 = Vector2(5.0, 11.0)
const CHAT_FOR: float = 3.2
const NEIGHBOUR: float = 74.0

## Tests that are not about the walking switch it off (test_case.gd).
static var on_foot: bool = true

var seat: Vector2 = Vector2.ZERO

var _guest: Node2D
var _sprite: Sprite2D
var _interactable: Interactable = null
var _walker: HallWalker = null
var _delay: float = -1.0
var _chat_in: float = 0.0
var _chat_left: float = 0.0


static func of(guest: Node2D) -> GuestVisit:
	return guest.get_node_or_null(^"GuestVisit") as GuestVisit


static func follow(guest: Node2D, sprite: Sprite2D, interactable: Interactable = null) -> GuestVisit:
	var visit: GuestVisit = GuestVisit.new()
	visit.name = "GuestVisit"
	visit._guest = guest
	visit._sprite = sprite
	visit._interactable = interactable
	visit.seat = guest.position
	visit._chat_in = randf_range(CHAT_EVERY.x, CHAT_EVERY.y)
	guest.add_child(visit)
	visit._walker = HallWalker.new(guest)
	FolkPose.put(sprite, FolkPose.SIT)
	return visit


## Comes in from outside, `place` in the line at the door.
func come_in(place: int) -> void:
	if not on_foot or not _guest.is_inside_tree():
		be_seated()
		return
	_delay = FIRST_AFTER + NEXT_AFTER * place
	_guest.global_position = HallRoads.DOOR
	_show(0.0)
	_guest.reset_physics_interpolation()


## Comes a little after somebody else.
func lag(seconds: float) -> void:
	if _delay >= 0.0:
		_delay += seconds


## There already.
func be_seated() -> void:
	_delay = -1.0
	_walker.stop()
	_guest.position = seat
	_show(1.0)
	FolkPose.put(_sprite, FolkPose.SIT)


func is_walking() -> bool:
	return _delay >= 0.0 or _walker.is_walking()


## Says something for a while.
func speak(seconds: float) -> void:
	_chat_left = maxf(_chat_left, seconds)


func _process(delta: float) -> void:
	if not _guest.visible:
		return
	if _delay >= 0.0:
		_delay -= delta
		if _delay < 0.0:
			_walker.go((_guest.get_parent() as Node2D).to_global(seat))
			EventBus.sfx_requested.emit(&"guest_door")
		return
	if _walker.is_walking():
		var there: bool = _walker.step(delta, SPEED)
		_show(clampf(_guest.global_position.distance_to(HallRoads.DOOR) / FADE_REACH, 0.0, 1.0))
		FolkPose.put(_sprite, FolkPose.STAND if _walker.waiting else FolkPose.WALK, _walker.heading)
		if there:
			be_seated()
			EventBus.sfx_requested.emit(&"chair_scrape")
		return
	_sit(delta)


func _sit(delta: float) -> void:
	_chat_in -= delta
	if _chat_in <= 0.0:
		_chat_in = randf_range(CHAT_EVERY.x, CHAT_EVERY.y)
		if _has_neighbour():
			_chat_left = CHAT_FOR
	_chat_left -= delta
	FolkPose.put(_sprite, FolkPose.CHAT if _chat_left > 0.0 else FolkPose.SIT)


func _has_neighbour() -> bool:
	for node: Node in _guest.get_tree().get_nodes_in_group(HallWalker.GROUP):
		var other: Node2D = node as Node2D
		if other != _guest and other.is_visible_in_tree() and other.global_position.distance_to(_guest.global_position) < NEIGHBOUR:
			return true
	return false


func _show(alpha: float) -> void:
	_guest.modulate.a = alpha
	if _interactable != null and _guest.visible:
		_interactable.enabled = alpha > 0.5
