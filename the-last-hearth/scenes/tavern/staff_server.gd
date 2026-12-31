class_name StaffServer
extends StaffMember
## The server (Lô Nhân Viên): waits by the counter; every `serve_interval` seconds picks a customer
## whose dish is in the stash (and who has nothing new to tell Maren) or a lodger waiting for
## breakfast, walks over carrying the dish and serves it, the customer adding a tip. Then walks back.

enum State { IDLE, TO_TABLE, BACK }

const WALK_SPEED: float = 70.0
const REACH: float = 6.0

## Where the dish sits on the raised tray of each drawn view (px from the feet; side faces right).
const TRAY_SPOTS: Dictionary[StringName, Vector2] = {&"down": Vector2(10, -34), &"up": Vector2(-10, -34), &"side": Vector2(5, -34)}

## Group of the customer nodes (set by customer.gd).
const CUSTOMER_GROUP: StringName = &"tavern_customers"

## The guest-room desk, for breakfasts.
@export var ledger_path: NodePath

var state: State = State.IDLE
var _home: Vector2 = Vector2.ZERO
var _wait: float = 0.0
## The customer node, or the room index (int) for a breakfast.
var _target: Variant = null
var _carrying: ItemData = null
var _ledger: Node2D = null
## Way walked this frame, for the drawing.
var _heading: Vector2 = Vector2.ZERO


func _ready() -> void:
	super()
	_home = global_position
	_wait = data.serve_interval if data != null else 0.0
	if not ledger_path.is_empty():
		_ledger = get_node_or_null(ledger_path) as Node2D


func _process(delta: float) -> void:
	super(delta)
	if not visible or not is_working():
		_go_home_now()
		return
	match state:
		State.IDLE:
			_wait -= delta
			if _wait <= 0.0:
				_wait = data.serve_interval
				_pick_target()
		State.TO_TABLE:
			if not _target_valid():
				_start_back()
			elif _walk_to(_target_spot(), delta):
				_serve_target()
				_start_back()
		State.BACK:
			if _walk_to(_home, delta):
				state = State.IDLE


func get_carrying() -> ItemData:
	return _carrying


func _pick_target() -> void:
	for node: Node in get_tree().get_nodes_in_group(CUSTOMER_GROUP):
		if node.call(&"can_staff_serve"):
			_target = node
			_carrying = (node.get(&"data") as CustomerData).wanted_item
			state = State.TO_TABLE
			return
	var inn: InnBook = GameState.inn
	for i: int in inn.room_count():
		if inn.get_state(i) != InnBook.RoomState.BREAKFAST:
			continue
		var lodger: CustomerData = CustomerDB.get_customer(inn.get_guest(i))
		if _ledger != null and lodger != null and GameState.stash.count_of(lodger.breakfast_item) > 0:
			_target = i
			_carrying = lodger.breakfast_item
			state = State.TO_TABLE
			return


func _target_valid() -> bool:
	if _target is int:
		return GameState.inn.get_state(_target) == InnBook.RoomState.BREAKFAST and GameState.stash.count_of(_carrying) > 0
	return is_instance_valid(_target) and (_target as Node).call(&"can_staff_serve")


func _target_spot() -> Vector2:
	if _target is int:
		return _ledger.global_position + Vector2(0, 14)
	return (_target as Node2D).global_position + Vector2(0, 12)


func _serve_target() -> void:
	if _target is int:
		if GameState.serve_breakfast(_target, data.tip):
			EventBus.staff_served.emit(_carrying, GameState.get_hearth_table().breakfast_tip + data.tip)
	else:
		(_target as Node).call(&"serve_by_staff", data)


func _start_back() -> void:
	_target = null
	_carrying = null
	state = State.BACK


func _go_home_now() -> void:
	if state != State.IDLE:
		_start_back()
		global_position = _home
		state = State.IDLE


func _walk_to(spot: Vector2, delta: float) -> bool:
	_heading = spot - global_position
	global_position = global_position.move_toward(spot, WALK_SPEED * delta)
	return global_position.distance_to(spot) <= REACH


func _art_view() -> StringName:
	if state == State.IDLE:
		return &"down"
	return SpriteAnimator.direction_name(_heading)


func _art_action() -> StringName:
	return &"idle" if state == State.IDLE else StringName("walk_%s" % _art_view())


func _art_flipped() -> bool:
	return _art_view() == &"side" and _heading.x < 0.0


func _draw() -> void:
	super()
	if get_art_frame() != null:
		if _carrying != null and _carrying.icon != null:
			var spot: Vector2 = TRAY_SPOTS[_art_view()]
			if _art_flipped():
				spot.x = -spot.x
			draw_texture_rect(_carrying.icon, Rect2(spot + Vector2(-6, -10), Vector2(12, 12)), false)
		return
	# The tray, with the dish on it while carrying one.
	draw_line(Vector2(5, -10), Vector2(12, -10), Color(0.75, 0.75, 0.8), 1.0)
	if _carrying != null:
		draw_circle(Vector2(8.5, -12), 2.0, Color(0.95, 0.7, 0.3))
