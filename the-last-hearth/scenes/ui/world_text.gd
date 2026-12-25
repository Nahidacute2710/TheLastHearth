class_name WorldText
extends Node2D
## C3 playtest: a short line of text in the world (a boss prompt over the furnace, a
## roar). Floats up a little, then fades. Uses the main theme font (Vietnamese glyphs).
## A9: over() ties the line to a target: it stays above the target's head and picks the nearest
## spot that covers no figure, no other line and no bar. Maren's own thoughts are not here, they
## go to ThoughtBand.

const THEME: Theme = preload("res://resources/ui/main_theme.tres")
const OUTLINE: Color = Color(0.08, 0.07, 0.1)

var text: String = ""
var color: Color = Color(1.0, 0.95, 0.8)
var life: float = 2.0
var rise_speed: float = 6.0
var font_size: int = 10
## Blinks (on/off every BLINK seconds) instead of a steady fade-in.
var blink: bool = false

const BLINK: float = 0.18
const GROUP: StringName = &"world_texts"
## Space between the text and a head / the screen edge, and the step of the search for a free spot.
const GAP: float = 3.0
const EDGE: float = 4.0
const STEP: float = 6.0
const SEARCH_STEPS: int = 14

var _left: float = 0.0
var _target: Node2D = null
var _has_target: bool = false
var _clearance: float = 0.0
## Tallest the target has been (px over its origin), so its animation does not shake the line.
var _head: float = 0.0
var _shift: Vector2 = Vector2.ZERO


static func show_at(parent: Node, at: Vector2, line: String, tint: Color, seconds: float, blinking: bool = false) -> WorldText:
	var label: WorldText = WorldText.new()
	label.text = line
	label.color = tint
	label.life = seconds
	label.blink = blinking
	parent.add_child(label)
	label.global_position = at
	return label


## A line that stays over the head of `target` and goes away with it. `clearance`: extra px kept
## free over the head (bars or lights drawn there).
static func over(target: Node2D, line: String, tint: Color, seconds: float, blinking: bool = false, clearance: float = 0.0) -> WorldText:
	var label: WorldText = WorldText.new()
	label.text = line
	label.color = tint
	label.life = seconds
	label.blink = blinking
	label.rise_speed = 0.0
	label._target = target
	label._has_target = true
	label._clearance = clearance
	target.get_parent().add_child(label)
	label._follow()
	return label


## D1/D2: the last words of someone who is leaving: they stay where that person stood, clear of
## everyone else's head, also after the body is gone.
static func farewell(who: Enemy, line: String, tint: Color, seconds: float) -> WorldText:
	var place: Node2D = Node2D.new()
	who.get_parent().add_child(place)
	place.global_position = who.global_position
	place.reset_physics_interpolation()
	var tween: Tween = place.create_tween()
	tween.tween_interval(seconds + 0.1)
	tween.tween_callback(place.queue_free)
	return over(place, line, tint, seconds, false, maxf(who.get_head_height() * who.global_scale.y - FigureBounds.FALLBACK_SIZE.y, 0.0))


## Global rect the letters cover.
func get_text_rect() -> Rect2:
	return _rect_at(global_position)


func _ready() -> void:
	add_to_group(GROUP)
	Vfx.make_unshaded(self)
	z_index = 30
	_left = life


func _process(delta: float) -> void:
	_left -= delta
	if _has_target:
		if _target == null or not is_instance_valid(_target) or not _target.is_inside_tree():
			queue_free()
			return
		_follow()
	position.y -= rise_speed * delta
	queue_redraw()
	if _left <= 0.0:
		queue_free()


func _rect_at(at: Vector2) -> Rect2:
	var font: Font = THEME.default_font
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var ascent: float = font.get_ascent(font_size)
	return Rect2(at.x - width * 0.5 - 1.0, at.y - ascent, width + 2.0, ascent + font.get_descent(font_size))


func _follow() -> void:
	_head = maxf(_head, _target.global_position.y - FigureBounds.of(_target).position.y)
	var base: Vector2 = _target.global_position + Vector2(0.0, -_head - _clearance - GAP - THEME.default_font.get_descent(font_size))
	var view: Rect2 = _free_view()
	var blockers: Array[Rect2] = _blockers()
	if not _is_free(base + _shift, view, blockers):
		_shift = _find_shift(base, view, blockers)
	global_position = (base + _shift).round()


## The part of the world on screen that no bar covers.
func _free_view() -> Rect2:
	var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	var top: float = maxf(ScreenInsets.top(get_tree()), 0.0) + EDGE
	var bottom: float = ScreenInsets.bottom(get_tree()) + EDGE
	return view.grow_individual(-EDGE, -top, -EDGE, -bottom)


## Everything on screen the line must not cover: Maren, enemies, older lines.
func _blockers() -> Array[Rect2]:
	var blockers: Array[Rect2] = []
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self:
			break
		blockers.append((node as WorldText).get_text_rect())
	var level: Level = SceneRouter.get_current_level()
	if level != null and level.get_player() != null:
		blockers.append(FigureBounds.of(level.get_player()))
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Node2D = node as Node2D
		if enemy != null and enemy.global_position.distance_squared_to(_target.global_position) < 40000.0:
			blockers.append(FigureBounds.of(enemy))
	return blockers


func _is_free(at: Vector2, view: Rect2, blockers: Array[Rect2]) -> bool:
	var rect: Rect2 = _rect_at(at)
	if not view.encloses(rect):
		return false
	for blocker: Rect2 in blockers:
		if blocker.intersects(rect):
			return false
	return true


## Straight over the head first (slid in from the screen edge), then higher, then to each side.
func _find_shift(base: Vector2, view: Rect2, blockers: Array[Rect2]) -> Vector2:
	var half: float = _rect_at(base).size.x * 0.5
	var inside: float = clampf(base.x, view.position.x + half, maxf(view.end.x - half, view.position.x + half)) - base.x
	for side: float in [0.0, half + 24.0, -half - 24.0, half * 2.0 + 24.0, -half * 2.0 - 24.0]:
		for step: int in SEARCH_STEPS:
			for up: float in ([-1.0] if side == 0.0 else [-1.0, 1.0]):
				var shift: Vector2 = Vector2(inside + side, up * step * STEP)
				if _is_free(base + shift, view, blockers):
					return shift
	return Vector2(inside, 0.0)


func _draw() -> void:
	if blink and not GameSettings.flashes_reduced and int((life - _left) / BLINK) % 2 == 1:
		return
	var font: Font = THEME.default_font
	var alpha: float = clampf(_left / 0.4, 0.0, 1.0)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at: Vector2 = Vector2(-width * 0.5, 0.0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, 3, Color(OUTLINE, alpha))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(color, alpha))
