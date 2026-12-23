class_name CartPuzzle
extends Node2D
## Mine cart of 2-05 (C2, MINE_LEVEL_DESIGN.md §3.1). Two switch levers (E) set the track; hitting
## the cart with a weapon sends it rolling. With switch A left and B right it smashes the fence
## (`flag_id` set: the FLAG_GATE of the doorway opens for good); otherwise it ends in the dead end
## and rolls back after RETURN_TIME s. No penalty.

signal fence_broken

const ROLL_TIME: float = 0.8
const RETURN_TIME: float = 3.0

@export var flag_id: StringName = &""
@export var lever_offsets: PackedVector2Array = [Vector2(-48, 24), Vector2(16, 24)]
## Lever positions that win (false = left, true = right).
@export var solution: Array[bool] = [false, true]
@export var fence_offset: Vector2 = Vector2(0, 80)
@export var dead_end_offset: Vector2 = Vector2(96, 0)

var levers: Array[bool] = [true, false]
var _cart: Node2D = null
var _rolling: bool = false
var _back_left: float = -1.0


func _ready() -> void:
	ArtStyle.watch(self)
	for i: int in lever_offsets.size():
		var area: Interactable = WorldProp.make_interactable(self, 14.0, &"PROMPT_PULL_LEVER")
		area.position = lever_offsets[i]
		area.interacted.connect(func(_actor: Node2D) -> void: toggle(i))
	_cart = Node2D.new()
	_cart.name = "Cart"
	add_child(_cart)
	var hurtbox: HurtboxComponent = HurtboxComponent.new()
	hurtbox.collision_layer = 16
	hurtbox.collision_mask = 0
	hurtbox.takes_mining_damage = true
	hurtbox.hit_sfx = &"ore_hit"
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(18, 14)
	shape.shape = rect
	hurtbox.add_child(shape)
	_cart.add_child(hurtbox)
	hurtbox.hurt.connect(func(_damage: int, _knockback: Vector2, _source: Node2D) -> void: push())
	if is_solved():
		_cart.position = fence_offset
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _back_left >= 0.0:
		_back_left -= delta
		if _back_left < 0.0:
			_roll_to(Vector2.ZERO, false)


func is_solved() -> bool:
	return GameState.world.has(flag_id)


func toggle(index: int) -> void:
	if _rolling or is_solved():
		return
	levers[index] = not levers[index]
	EventBus.sfx_requested.emit(&"lever")
	queue_redraw()


func is_track_right() -> bool:
	return levers == solution


## A weapon hit: the cart rolls along the track the levers set.
func push() -> bool:
	if _rolling or is_solved() or _cart.position != Vector2.ZERO:
		return false
	_roll_to(fence_offset if is_track_right() else dead_end_offset, is_track_right())
	return true


func is_rolling() -> bool:
	return _rolling


func _roll_to(target: Vector2, smash: bool) -> void:
	_rolling = true
	EventBus.sfx_requested.emit(&"beetle_crash" if smash else &"rock_throw")
	var tween: Tween = create_tween()
	tween.tween_property(_cart, "position", target, ROLL_TIME)
	await tween.finished
	_rolling = false
	if smash:
		GameState.world.set_flag(flag_id)
		EventBus.toast_requested.emit(tr(&"TOAST_FENCE_BROKEN"))
		fence_broken.emit()
	elif target != Vector2.ZERO:
		_back_left = RETURN_TIME
	queue_redraw()


func _process(_delta: float) -> void:
	if _rolling:
		queue_redraw()


func _draw() -> void:
	var rail: Color = Color(0.4, 0.38, 0.36)
	draw_line(Vector2.ZERO, fence_offset, rail, 2.0)
	draw_line(Vector2.ZERO, dead_end_offset, rail, 2.0)
	draw_rect(Rect2(dead_end_offset + Vector2(8, -8), Vector2(4, 16)), Color(0.5, 0.35, 0.2))
	for i: int in lever_offsets.size():
		var at: Vector2 = lever_offsets[i]
		draw_rect(Rect2(at + Vector2(-5, 0), Vector2(10, 4)), Color(0.3, 0.3, 0.32))
		draw_line(at, at + Vector2(6 if levers[i] else -6, -10), Color(0.8, 0.7, 0.4), 2.0)
		draw_string(ThemeDB.fallback_font, at + Vector2(-3, 14), "AB"[i] if i < 2 else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	var c: Vector2 = _cart.position if _cart != null else Vector2.ZERO
	if ArtStyle.draw(self, "res://assets/environments/mine/env_mine_cart.png", c + Vector2(-16, -10)):
		return
	draw_rect(Rect2(c + Vector2(-9, -7), Vector2(18, 12)), Color(0.45, 0.3, 0.2))
	draw_circle(c + Vector2(-6, 6), 2.5, Color(0.2, 0.2, 0.2))
	draw_circle(c + Vector2(6, 6), 2.5, Color(0.2, 0.2, 0.2))
