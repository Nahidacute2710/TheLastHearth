class_name PlayerLunch
extends Node2D
## Eating from the lunch box underground (D1, COMBAT_V2.md §2.5): one second of standing nearly
## still. A hit, a dodge, a blow or the guard interrupts it and the dish stays packed.
## GameState.eat_lunch() does the rest. A small ring above Maren shows the progress. Values 🧪.

signal eaten(item: ItemData)
signal interrupted

const EAT_TIME: float = 1.0
const MOVE_FACTOR: float = 0.35
const HEAL: int = 2
const RING_AT: Vector2 = Vector2(0, -42)
const RING_COLOR: Color = Color(1.0, 0.8, 0.45)
const RING_BACK: Color = Color(0.05, 0.05, 0.08, 0.75)

var player: Player = null

var _left: float = 0.0


func _ready() -> void:
	Vfx.make_unshaded(self)
	z_index = 5


## Starts eating the first packed dish. False when there is nothing to eat or Maren is busy.
func start() -> bool:
	if is_eating() or not SceneRouter.in_expedition():
		return false
	if GameState.lunchbox.is_empty():
		EventBus.toast_requested.emit(tr(&"TOAST_LUNCH_EMPTY"))
		return false
	_left = EAT_TIME
	EventBus.sfx_requested.emit(&"pickup")
	queue_redraw()
	return true


func is_eating() -> bool:
	return _left > 0.0


func move_factor() -> float:
	return MOVE_FACTOR if is_eating() else 1.0


func interrupt() -> void:
	if not is_eating():
		return
	_left = 0.0
	queue_redraw()
	interrupted.emit()


func _physics_process(delta: float) -> void:
	if not is_eating():
		return
	_left -= delta
	queue_redraw()
	if _left > 0.0:
		return
	_left = 0.0
	var item: ItemData = GameState.eat_lunch()
	if item == null:
		return
	player.get_health().heal(HEAL)
	EventBus.sfx_requested.emit(&"hearth_kindle")
	EventBus.toast_requested.emit(tr(&"TOAST_ATE_FOOD") % [tr(item.name_key), item.get_buff_text()])
	if Vfx.enabled():
		Vfx.flash_light(player.get_parent(), player.global_position + Vector2(0, -10), Vfx.FIRE_YELLOW, 40.0, 0.8, 0.5)
	eaten.emit(item)


func _draw() -> void:
	if not is_eating() or GameState.lunchbox.is_empty():
		return
	draw_circle(RING_AT, 11.0, RING_BACK)
	var icon: Texture2D = GameState.lunchbox[0].icon
	if icon != null:
		draw_texture(icon, RING_AT - icon.get_size() * 0.5)
	draw_arc(RING_AT, 11.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - _left / EAT_TIME), 24, RING_COLOR, 2.0)
