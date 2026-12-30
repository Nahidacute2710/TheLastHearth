class_name MenuBackdrop
extends Control
## D6: the picture behind the main menu: the inn from the road, at night, ash falling. The
## painted layers come from tools/pixel_art/paint_menu.py; what moves is drawn here from one clock.
## Once the story is finished (never in the demo) far hearths burn on the hills as well.

const SKY: Texture2D = preload("res://assets/ui/menu/ui_menu_sky.png")
const INN: Texture2D = preload("res://assets/ui/menu/ui_menu_inn.png")
const FRONT: Texture2D = preload("res://assets/ui/menu/ui_menu_front.png")
## Same numbers as in paint_menu.py / inn_scene.py.
const INN_AT: Vector2 = Vector2(392, 294)
const WINDOWS: Array[Rect2] = [Rect2(16, -74, 15, 17), Rect2(54, -74, 15, 17), Rect2(128, -74, 15, 17), Rect2(166, -74, 15, 17),
	Rect2(18, -33, 24, 18), Rect2(126, -33, 26, 18), Rect2(89, -35, 13, 35), Rect2(92, -122, 13, 14)]
const FLUE: Vector2 = Vector2(554, 102)
const LAMP: Vector2 = Vector2(308, 267)
## The big windows somebody walks past now and then.
const PASSED: Array[int] = [4, 5]
const PASS_EVERY: float = 9.0
const PASS_TIME: float = 2.6
const FAR_FIRES: Array[Vector2] = [Vector2(58, 243), Vector2(112, 262), Vector2(163, 246), Vector2(212, 224), Vector2(258, 250), Vector2(287, 268), Vector2(352, 233)]
const FLAKES: int = 90
const GROUND_ROWS: float = 40.0
const PUFFS: int = 16
const PUFF_LIFE: float = 7.0
const SMOKE: Array[Color] = [Color("5f6670"), Color("3e4452"), Color("2e2838")]

## Far hearths on the hills (set by the menu).
var far_fires: bool = false

var _time: float = 0.0
var _glow: Control = null
var _halo: GradientTexture2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_halo = GradientTexture2D.new()
	_halo.width = 64
	_halo.height = 64
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	_halo.gradient = gradient
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	queue_redraw()
	_glow.queue_redraw()


static func _noise(index: int, salt: float) -> float:
	return fposmod(sin(index * 127.1 + salt * 311.7) * 43758.5453, 1.0)


## Fire never burns the same twice: three slow waves, a different start for every window.
func _flicker(index: int) -> float:
	return 0.5 + 0.22 * sin(_time * 2.1 + index * 1.7) + 0.16 * sin(_time * 5.3 + index * 2.9) + 0.1 * sin(_time * 11.0 + index)


func _draw() -> void:
	draw_texture(SKY, Vector2.ZERO)
	if far_fires:
		for i: int in FAR_FIRES.size():
			_draw_far_fire(i)
	_draw_smoke()
	draw_texture(INN, Vector2.ZERO)
	_draw_ground_below(INN)
	_draw_passer()
	_draw_ash(0, FLAKES / 2)
	draw_texture(FRONT, Vector2.ZERO)
	_draw_ground_below(FRONT)
	_draw_ash(FLAKES / 2, FLAKES)


## D6.1: on a 16:10 screen the frosty ground goes on below the picture: its last rows, turned over and back.
func _draw_ground_below(picture: Texture2D) -> void:
	var end: Vector2 = picture.get_size()
	var turned: bool = true
	var y: float = end.y
	while y < size.y:
		var from: Rect2 = Rect2(0.0, end.y - GROUND_ROWS, end.x, GROUND_ROWS)
		draw_texture_rect_region(picture, Rect2(0.0, y, end.x, GROUND_ROWS * (-1.0 if turned else 1.0)), from)
		turned = not turned
		y += GROUND_ROWS


func _draw_far_fire(index: int) -> void:
	var at: Vector2 = FAR_FIRES[index]
	for k: int in 5:
		var up: float = fposmod(_time * 3.0 + k * 4.0 + index * 5.0, 20.0)
		draw_rect(Rect2((at + Vector2(sin(up * 0.3 + index) * 2.0 + up * 0.25, -5.0 - up)).floor(), Vector2.ONE * 2.0), Color(SMOKE[0], 0.4 * (1.0 - up / 20.0)))
	draw_rect(Rect2(at + Vector2(-3, -2), Vector2(7, 4)), Vfx.ASH_BLACK)
	draw_rect(Rect2(at + Vector2(-1, -1), Vector2(3, 3)), Vfx.FIRE_ORANGE)
	draw_rect(Rect2(at + Vector2(-1 if _flicker(index) > 0.5 else 0, 0), Vector2(2, 2)), Vfx.GOLD)


func _draw_smoke() -> void:
	for i: int in PUFFS:
		var age: float = fposmod(_time + PUFF_LIFE * i / PUFFS, PUFF_LIFE) / PUFF_LIFE
		var at: Vector2 = FLUE + Vector2(-46.0 * age * age - 8.0 * age + sin(age * 7.0 + i) * 3.0, -92.0 * age)
		var wide: float = roundf(3.0 + 11.0 * age)
		var tint: Color = Color(SMOKE[mini(int(age * 3.0), 2)], 0.55 * (1.0 - age))
		draw_rect(Rect2((at - Vector2(wide, wide * 0.6) * 0.5).floor(), Vector2(wide, roundf(wide * 0.6))), tint)
		draw_rect(Rect2((at - Vector2(wide * 0.6, wide) * 0.5).floor(), Vector2(roundf(wide * 0.6), wide)), tint)


## Somebody is up: a shape goes by behind one of the big windows.
func _draw_passer() -> void:
	var turn: int = int(_time / PASS_EVERY)
	var share: float = fposmod(_time, PASS_EVERY) / PASS_TIME
	if share >= 1.0:
		return
	var window: Rect2 = WINDOWS[PASSED[turn % PASSED.size()]]
	window.position += INN_AT
	var x: float = lerpf(window.position.x - 8.0, window.end.x + 8.0, share if turn % 4 < 2 else 1.0 - share)
	for part: Rect2 in [Rect2(x - 3, window.position.y + 4, 6, 6), Rect2(x - 5, window.position.y + 10, 10, 10)]:
		var seen: Rect2 = part.intersection(window)
		if seen.has_area():
			draw_rect(Rect2(seen.position.round(), seen.size.round()), Color(Vfx.WINE.darkened(0.55), 0.75))


func _draw_ash(from: int, to: int) -> void:
	var depth: float = size.y + 20.0
	for i: int in range(from, to):
		var near: float = 0.35 + 0.65 * _noise(i, 3.0)
		var fall: float = fposmod(_noise(i, 1.0) * depth + _time * (9.0 + 20.0 * near), depth) - 10.0
		var x: float = fposmod(_noise(i, 2.0) * 660.0 - _time * 7.0 * near + sin(_time * 0.7 + i) * 7.0, 660.0) - 10.0
		var tint: Color = Vfx.ASH_LIGHT if i % 9 else Vfx.FIRE_ORANGE
		draw_rect(Rect2(Vector2(x, fall).floor(), Vector2.ONE * (2.0 if near > 0.86 else 1.0)), Color(tint, 0.25 + 0.5 * near))


func _draw_glow() -> void:
	for i: int in WINDOWS.size():
		var window: Rect2 = WINDOWS[i]
		var middle: Vector2 = INN_AT + window.get_center()
		var reach: Vector2 = window.size * 3.0 + Vector2(14, 14)
		_glow.draw_texture_rect(_halo, Rect2(middle - reach * 0.5, reach), false, Color(Vfx.FIRE_ORANGE, 0.16 + 0.2 * _flicker(i)))
	_glow.draw_texture_rect(_halo, Rect2(LAMP - Vector2(34, 34), Vector2(68, 68)), false, Color(Vfx.FIRE_YELLOW, 0.2 + 0.14 * _flicker(20)))
	_glow.draw_texture_rect(_halo, Rect2(FLUE - Vector2(20, 14), Vector2(40, 24)), false, Color(Vfx.EMBER_RED, 0.3 + 0.3 * _flicker(9)))
	if far_fires:
		for i: int in FAR_FIRES.size():
			_glow.draw_texture_rect(_halo, Rect2(FAR_FIRES[i] - Vector2(15, 12), Vector2(30, 24)), false, Color(Vfx.FIRE_ORANGE, 0.25 + 0.3 * _flicker(i + 30)))
