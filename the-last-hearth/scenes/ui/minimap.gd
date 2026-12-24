class_name Minimap
extends Control
## D1: the small map at the top right on fixed floors made of one-screen rooms: rooms Maren has been
## in (filled), rooms behind a door she has seen but not taken (outline and "?"), locked doors, the
## lift, the lantern altar and the stairs. What she has seen is kept in the save as world flags.

const FLAG: String = "seen_%s"
const CELL: Vector2 = Vector2(13, 8)
const GAP: float = 3.0
const MARGIN: float = 4.0
const BACK: Color = Color(0.03, 0.03, 0.06, 0.62)
const SEEN: Color = Color("5c6675")
const SEEN_EDGE: Color = Color("9aa3ad")
const HERE: Color = Color("ffb35c")
const UNKNOWN: Color = Color("9aa3ad")
const DOOR: Color = Color("cfd8e0")
const LOCKED: Color = Color("e0603a")
const REST: Color = Color("ffd35c")
const BOSS: Color = Color("c03a3a")

var level: FixedDungeon = null
var current: int = -1

var _low: Vector2i = Vector2i.ZERO
var _time: float = 0.0
var _marks: Dictionary[int, StringName] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	EventBus.level_changed.connect(_on_level_changed)


func _on_level_changed(_id: StringName) -> void:
	var now: FixedDungeon = SceneRouter.get_current_level() as FixedDungeon
	level = now if now != null and now.has_room_view() else null
	visible = level != null
	current = -1
	_marks.clear()
	if level == null:
		return
	_low = level.layout.cells[0]
	var high: Vector2i = _low
	for i: int in level.layout.cells.size():
		if level.is_secret_room(i) and not is_seen(i):
			continue
		_low = _low.min(level.layout.cells[i])
		high = high.max(level.layout.cells[i])
	for child: Node in level.get_node("%Entities").get_children():
		var index: int = int(child.get_meta(&"room_index", -1))
		if child is LiftStation:
			_marks[index] = &"lift"
		elif child is MineStairs and (child as MineStairs).going_down:
			_marks[index] = &"stairs"
		elif child is SilentAltar:
			_marks[index] = &"rest"
		elif child is MiniBossSpawn or child is BossEnemy:
			_marks[index] = &"boss"
	size = Vector2(high - _low + Vector2i.ONE) * (CELL + Vector2(GAP, GAP)) - Vector2(GAP, GAP) + Vector2(MARGIN, MARGIN) * 2.0
	position = Vector2(get_viewport_rect().size.x - size.x - 6.0, 36.0) - (get_parent() as Control).global_position
	level.room_view.room_changed.connect(_on_room_changed)
	if level.room_view.room >= 0:
		_on_room_changed(level.room_view.room)


func _on_room_changed(index: int) -> void:
	current = index
	var before: bool = is_seen(index)
	GameState.world.set_flag(StringName(FLAG % level.get_room_id(index)))
	if not before and level.is_secret_room(index):
		_on_level_changed(&"")  # the map grows by the secret room
	queue_redraw()


func is_seen(index: int) -> bool:
	return GameState.world.has(StringName(FLAG % level.get_room_id(index)))


## A door of a seen room leads there, but Maren has not been in.
func is_known(index: int) -> bool:
	if level.is_secret_room(index):
		return is_seen(index) or index == level.revealed_room()
	for link: Vector2i in level.layout.links:
		if (link.x == index and is_seen(link.y)) or (link.y == index and is_seen(link.x)):
			return true
	return false


func _process(delta: float) -> void:
	if level == null or not is_instance_valid(level):
		return
	_time += delta
	if Engine.get_process_frames() % 6 == 0:
		queue_redraw()


func _box(index: int) -> Rect2:
	var cell: Vector2 = Vector2(level.layout.cells[index] - _low)
	return Rect2(Vector2(MARGIN, MARGIN) + cell * (CELL + Vector2(GAP, GAP)), CELL)


func _draw() -> void:
	if level == null or not is_instance_valid(level):
		return
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	for link: FloorLink in level.floor_data.links:
		_draw_link(link)
	for i: int in level.layout.cells.size():
		if is_seen(i):
			_draw_room(i)
		elif is_known(i):
			var box: Rect2 = _box(i)
			draw_rect(box.grow(-0.5), Color(UNKNOWN, 0.55), false, 1.0)
			_draw_unknown(box.get_center())
	if current >= 0:
		var box: Rect2 = _box(current)
		draw_rect(box.grow(0.5), HERE, false, 1.0)
		if fmod(_time, 1.0) < 0.6:
			draw_rect(Rect2(box.get_center() - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)


func _draw_room(index: int) -> void:
	var box: Rect2 = _box(index)
	draw_rect(box, SEEN)
	draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), SEEN_EDGE)
	var at: Vector2 = box.get_center()
	match _marks.get(index, &""):
		&"rest":
			draw_rect(Rect2(at + Vector2(-1, -2), Vector2(2, 4)), REST)
		&"lift":
			draw_colored_polygon([at + Vector2(-2.5, 1.5), at + Vector2(2.5, 1.5), at + Vector2(0, -2.5)], DOOR)
		&"stairs":
			draw_colored_polygon([at + Vector2(-2.5, -1.5), at + Vector2(2.5, -1.5), at + Vector2(0, 2.5)], DOOR)
		&"boss":
			draw_rect(Rect2(at + Vector2(-2, -2), Vector2(4, 3)), BOSS)
			draw_rect(Rect2(at + Vector2(-1, 1), Vector2(2, 1)), BOSS)


## A tiny question mark.
func _draw_unknown(at: Vector2) -> void:
	for dot: Vector2 in [Vector2(-1, -3), Vector2(0, -3), Vector2(1, -2), Vector2(0, -1), Vector2(0, 1)]:
		draw_rect(Rect2((at + dot).round(), Vector2.ONE), Color(UNKNOWN, 0.9))


func _draw_link(link: FloorLink) -> void:
	var a: int = level.room_index_of(link.a)
	var b: int = level.room_index_of(link.b)
	if not (is_seen(a) or is_seen(b)):
		return
	if link.kind == FloorLink.Kind.SKILL and not (is_seen(a) and is_seen(b)) and (level.is_secret_room(a) or level.is_secret_room(b)):
		return
	var middle: Vector2 = (_box(a).get_center() + _box(b).get_center()) * 0.5
	var flat: bool = level.layout.cells[a].y == level.layout.cells[b].y
	var bar: Vector2 = Vector2(GAP + 2.0, 2.0) if flat else Vector2(2.0, GAP + 2.0)
	draw_rect(Rect2((middle - bar * 0.5).round(), bar), DOOR if level.is_link_open(link) else LOCKED)
