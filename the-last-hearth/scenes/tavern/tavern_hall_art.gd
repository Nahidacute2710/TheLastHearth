class_name TavernHallArt
extends Node2D
## D2 (F): the painted main hall (tools/pixel_art/paint_tavern.py) instead of the tile layers, in
## "Đồ họa: Mới": one picture under everybody, chandeliers above everybody, and the lamps of the
## corners. What the picture shows as standing in the room (chimney, kegs, stairs) gets a body, only
## while the picture is shown. The tile layers stay for the outer walls' collision.

const HALL: Texture2D = preload("res://assets/environments/tavern/env_tavern_hall.png")
const FRONT: Texture2D = preload("res://assets/environments/tavern/env_tavern_hall_front.png")
## Over people, under effects and warnings (like the Mine's foreground).
const Z_FRONT: int = 3
## Painted things nobody walks through.
const SOLIDS: Array[Rect2] = [
	Rect2(576, 16, 66, 66),    # chimney breast
	Rect2(94, 16, 76, 54),     # kegs behind the counter
	Rect2(16, 120, 42, 104),   # stairs to the rooms
	Rect2(16, 16, 736, 24),    # the north wall is taller than one tile
]
## [place, colour, radius, energy, flickers]
const LAMPS: Array = [
	[Vector2(608, 104), Color(1.0, 0.58, 0.28), 160.0, 0.55, true],
	[Vector2(520, 96), Color(1.0, 0.66, 0.36), 84.0, 0.5, true],
	[Vector2(592, 384), Color(1.0, 0.46, 0.22), 88.0, 0.6, true],
	[Vector2(306, 200), Color(1.0, 0.78, 0.5), 120.0, 0.4, true],
	[Vector2(486, 226), Color(1.0, 0.78, 0.5), 120.0, 0.4, true],
	[Vector2(406, 60), Color(0.62, 0.8, 1.0), 70.0, 0.45, false],
	[Vector2(38, 134), Color(1.0, 0.72, 0.42), 60.0, 0.6, true],
	[Vector2(448, 456), Color(0.5, 0.66, 1.0), 74.0, 0.5, false],
]

var _bodies: Array[CollisionShape2D] = []
var _lamps: Array[PointLight2D] = []
var _time: float = 0.0


func _ready() -> void:
	_picture(HALL, Level.Z_FLOOR)
	_picture(FRONT, Z_FRONT)
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "PaintedSolids"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for rect: Rect2 in SOLIDS:
		var shape: CollisionShape2D = CollisionShape2D.new()
		var box: RectangleShape2D = RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		shape.position = rect.get_center()
		body.add_child(shape)
		_bodies.append(shape)
	for lamp: Array in LAMPS:
		var light: PointLight2D = PointLight2D.new()
		light.texture = Vfx.light_texture()
		light.position = lamp[0]
		light.color = lamp[1]
		light.texture_scale = float(lamp[2]) / 32.0
		light.energy = lamp[3]
		light.set_meta(&"base", lamp[3])
		light.set_meta(&"flickers", lamp[4])
		add_child(light)
		_lamps.append(light)
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: _apply_style())
	_apply_style()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	for i: int in _lamps.size():
		if bool(_lamps[i].get_meta(&"flickers")):
			_lamps[i].energy = float(_lamps[i].get_meta(&"base")) * (1.0 + 0.06 * sin(_time * 6.7 + i * 1.9) + 0.05 * sin(_time * 12.3 + i))


func _picture(texture: Texture2D, z: int) -> void:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.z_as_relative = false
	sprite.z_index = z
	add_child(sprite)


func _apply_style() -> void:
	var on: bool = ArtStyle.is_v2()
	visible = on
	for shape: CollisionShape2D in _bodies:
		shape.set_deferred(&"disabled", not on)
	for layer: String in ["Floor", "Walls"]:
		(get_parent().get_node(layer) as CanvasItem).visible = not on
