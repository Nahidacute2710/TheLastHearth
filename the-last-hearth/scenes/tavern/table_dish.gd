class_name TableDish
extends Node2D
## D7: the dish somebody ordered, on the table (or the bench) beside them: the right one, steaming, an
## empty bowl when they are done, then cleared away. A picture only.

enum State { HOT, EMPTY }

const EMPTY_ART: Texture2D = preload("res://assets/environments/tavern/decor/env_decor_empty_bowl.png")
## Served cold: no steam.
const COLD: Array[StringName] = [&"honey_wine", &"night_berry_tart", &"moss_cake", &"lantern_bread"]
const PUFFS: int = 4
const RISE: float = 15.0
const STEAM: Color = Color(0.95, 0.93, 0.88)
const CLEARED_AFTER: float = 9.0
const FADE: float = 0.5

var item: ItemData = null
var state: State = State.HOT

var _lift: float = 0.0
var _time: float = 0.0
var _left: float = INF


## On `parent` (the y-sorted hall), its foot at `at`, drawn `lift` px above the floor.
static func serve(parent: Node, dish: ItemData, at: Vector2, lift: float) -> TableDish:
	var plate: TableDish = TableDish.new()
	plate.item = dish
	plate.position = at
	plate._lift = lift
	plate.add_to_group(&"table_dishes")
	parent.add_child(plate)
	return plate


func is_steaming() -> bool:
	return state == State.HOT and item != null and not COLD.has(item.id)


## Eaten up: the bowl stays until somebody clears the table.
func finish() -> void:
	state = State.EMPTY
	_left = CLEARED_AFTER
	queue_redraw()


## Whoever wipes the table takes it along.
func clear_away() -> void:
	_left = minf(_left, FADE)


func _ready() -> void:
	EventBus.day_changed.connect(func(_day: int) -> void: queue_free())


func _process(delta: float) -> void:
	_time += delta
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	modulate.a = clampf(_left / FADE, 0.0, 1.0)
	if is_steaming():
		queue_redraw()


func _draw() -> void:
	if state == State.EMPTY:
		draw_texture(EMPTY_ART, Vector2(-6, -_lift - 6))
		return
	var icon: Texture2D = ArtStyle.texture_for(item.icon) if ArtStyle.use_new else null
	if icon == null:
		icon = item.icon
	draw_texture(icon, Vector2(-icon.get_width() * 0.5, -_lift - icon.get_height() + 3.0).round())
	if not is_steaming():
		return
	for i: int in PUFFS:
		var up: float = fmod(_time * 7.0 + i * RISE / PUFFS, RISE)
		var at: Vector2 = Vector2(sin(_time * 1.6 + i * 2.2 + up * 0.35) * 2.5 + (i % 2) * 3.0 - 1.5, -_lift - 10.0 - up)
		var size: float = 1.0 if up < 4.0 else 2.0
		draw_rect(Rect2(at.round(), Vector2(size, size)), Color(STEAM, 0.55 * (1.0 - up / RISE)))
