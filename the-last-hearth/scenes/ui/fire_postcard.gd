class_name FirePostcard
extends Control
## D4: while Maren shares the fire out, a small picture shows where each piece came down: a hearth she
## has walked past, dark, then lit. Top of the screen, under the bar; it takes no input.

const SIZE: Vector2 = Vector2(176, 84)
const TOP: float = 58.0
const STAY: float = 3.4
const LIGHT_AT: float = 0.7
## [picture, middle of the view in it]; SHARE_<n> names the place.
const PLACES: Array[Array] = [
	["mine/rooms/env_mine_room_1_09", Vector2(420, 96)], ["mine/rooms/env_mine_room_1_01", Vector2(430, 92)],
	["forest/rooms/env_forest_room_r2_09", Vector2(200, 108)], ["forest/rooms/env_forest_room_r4_v", Vector2(400, 140)],
	["ruins/rooms/env_ruins_room_v2_12", Vector2(150, 100)], ["ruins/rooms/env_ruins_room_v4_07", Vector2(396, 100)],
]

var shown: int = 0

var _picture: TextureRect = null
var _caption: Label = null
var _time: float = STAY


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	custom_minimum_size = SIZE + Vector2(0, 18)
	size = custom_minimum_size
	position = Vector2(-SIZE.x * 0.5, TOP)
	offset_left = -SIZE.x * 0.5
	offset_right = SIZE.x * 0.5
	offset_top = TOP
	offset_bottom = TOP + SIZE.y + 18.0
	_picture = TextureRect.new()
	_picture.size = SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_caption = Label.new()
	_caption.position = Vector2(-40, SIZE.y + 1.0)
	_caption.size = Vector2(SIZE.x + 80.0, 16)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_constant_override(&"outline_size", 4)
	_caption.add_theme_color_override(&"font_outline_color", Color(0.05, 0.04, 0.06))
	add_child(_caption)
	hide()
	EventBus.fire_shared.connect(show_place)
	EventBus.level_changed.connect(func(_id: StringName) -> void: hide())


func show_place(number: int) -> void:
	shown = clampi(number, 1, PLACES.size())
	var place: Array = PLACES[shown - 1]
	var cut: AtlasTexture = AtlasTexture.new()
	cut.atlas = load("res://assets/environments/%s.png" % place[0]) as Texture2D
	cut.region = Rect2((place[1] as Vector2) - SIZE * 0.5, SIZE)
	_picture.texture = cut
	_caption.text = "SHARE_%d" % shown
	_time = 0.0
	modulate.a = 0.0
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _time >= STAY:
		hide()
		return
	modulate.a = minf(minf(_time / 0.3, (STAY - _time) / 0.5), 1.0)
	var lit: float = clampf((_time - LIGHT_AT) / 0.6, 0.0, 1.0)
	_picture.modulate = Color(0.3, 0.33, 0.42).lerp(Color(1.15, 1.0, 0.86), lit)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2(-3, -3), SIZE + Vector2(6, 6)), Color("17131c"))
	draw_rect(Rect2(Vector2(-3, -3), SIZE + Vector2(6, 6)), Color("7a5236"), false, 1.0)
