class_name StaffServer
extends StaffMember
## The server (Lô Nhân Viên): waits by the counter; every `serve_interval` seconds picks a customer
## whose dish is in the stash (and who has nothing new to tell Maren) or a lodger waiting for
## breakfast, walks over carrying the dish and serves it, the customer adding a tip. Then walks back.
## D7: goes round tables and people (HallWalker), puts the dish down with both hands, and between two
## orders wipes the tables; an order always comes first.

enum State { IDLE, TO_TABLE, BACK, TO_WIPE, WIPING }

const WALK_SPEED: float = 70.0
const PUT_DOWN: float = 0.55
const WIPE_EVERY: float = 7.0
const WIPE_FOR: float = 2.8
## Behind each table, where the cloth reaches the top.
const TABLES: Array[Vector2] = [Vector2(224, 297), Vector2(112, 373), Vector2(384, 297), Vector2(248, 397), Vector2(700, 239)]
const TAKEN: float = 20.0
## Bowls this near are cleared while wiping.
const AT_HAND: float = 44.0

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
var _walker: HallWalker = null
## Still bent over the table, putting the dish down.
var _putting: float = 0.0
var _wipe_in: float = WIPE_EVERY
var _wiping: float = 0.0
var _table: int = 0


func _ready() -> void:
	super()
	_home = global_position
	_walker = HallWalker.new(self)
	_wait = data.serve_interval if data != null else 0.0
	if not ledger_path.is_empty():
		_ledger = get_node_or_null(ledger_path) as Node2D


func _process(delta: float) -> void:
	super(delta)
	if not visible or not is_working():
		_go_home_now()
		return
	if _putting > 0.0:
		_putting -= delta
		if _putting <= 0.0:
			_start_back()
		return
	if state in [State.IDLE, State.TO_WIPE, State.WIPING]:
		_wait -= delta
		if _wait <= 0.0:
			_wait = data.serve_interval
			_pick_target()
	match state:
		State.IDLE:
			_wipe_in -= delta
			if _wipe_in <= 0.0:
				_go_wipe()
		State.TO_TABLE:
			if not _target_valid():
				_start_back()
			elif _walker.step(delta, WALK_SPEED):
				_serve_target()
				_carrying = null
				_putting = PUT_DOWN
		State.BACK:
			if _walker.step(delta, WALK_SPEED):
				state = State.IDLE
		State.TO_WIPE:
			if _walker.step(delta, WALK_SPEED):
				state = State.WIPING
				_wiping = WIPE_FOR
				EventBus.sfx_requested.emit(&"cloth_wipe")
		State.WIPING:
			_wiping -= delta
			if _wiping <= 0.0:
				_start_back()


func is_walking() -> bool:
	return _walker.is_walking()


## The next table nobody sits behind; a bowl somebody left there goes along.
func _go_wipe() -> void:
	_wipe_in = WIPE_EVERY
	if not ArtStyle.is_v2():
		return
	for i: int in TABLES.size():
		var at: Vector2 = TABLES[(_table + i) % TABLES.size()]
		if _is_free(at):
			_table = (_table + i + 1) % TABLES.size()
			state = State.TO_WIPE
			_walker.go(at)
			for dish: Node in get_tree().get_nodes_in_group(&"table_dishes"):
				if (dish as TableDish).state == TableDish.State.EMPTY and (dish as TableDish).global_position.distance_to(at) < AT_HAND:
					(dish as TableDish).clear_away()
			return


func _is_free(at: Vector2) -> bool:
	for node: Node in get_tree().get_nodes_in_group(HallWalker.GROUP):
		if node != self and (node as Node2D).is_visible_in_tree() and (node as Node2D).global_position.distance_to(at) < TAKEN:
			return false
	return true


func get_carrying() -> ItemData:
	return _carrying


func _pick_target() -> void:
	for node: Node in get_tree().get_nodes_in_group(CUSTOMER_GROUP):
		if node.call(&"can_staff_serve"):
			_target = node
			_carrying = (node.get(&"data") as CustomerData).wanted_item
			_set_off()
			return
	var inn: InnBook = GameState.inn
	for i: int in inn.room_count():
		if inn.get_state(i) != InnBook.RoomState.BREAKFAST:
			continue
		var lodger: CustomerData = CustomerDB.get_customer(inn.get_guest(i))
		if _ledger != null and lodger != null and GameState.stash.count_of(lodger.breakfast_item) > 0:
			_target = i
			_carrying = lodger.breakfast_item
			_set_off()
			return


func _set_off() -> void:
	state = State.TO_TABLE
	_walker.go(_target_spot())


func _target_valid() -> bool:
	if _target is int:
		return GameState.inn.get_state(_target) == InnBook.RoomState.BREAKFAST and GameState.stash.count_of(_carrying) > 0
	return is_instance_valid(_target) and (_target as Node).call(&"can_staff_serve")


func _target_spot() -> Vector2:
	if _target is int:
		return _ledger.global_position + Vector2(0, 14)
	return (_target as Node2D).global_position + Vector2(0, 14)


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
	_walker.go(_home)


func _go_home_now() -> void:
	if state != State.IDLE:
		_start_back()
		_walker.stop()
		_putting = 0.0
		global_position = _home
		state = State.IDLE


func _art_view() -> StringName:
	return SpriteAnimator.direction_name(_walker.heading) if _walker.is_walking() else &"down"


func _art_action() -> StringName:
	if _putting > 0.0:
		return &"serve"
	if state == State.WIPING:
		return &"wipe"
	return StringName("walk_%s" % _art_view()) if _walker.is_walking() and not _walker.waiting else &"idle"


func _art_flipped() -> bool:
	return _art_view() == &"side" and _walker.heading.x < 0.0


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
