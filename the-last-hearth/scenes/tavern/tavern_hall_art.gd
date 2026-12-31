class_name TavernHallArt
extends Node2D
## D2 (F): the painted main hall (tools/pixel_art/paint_tavern.py) instead of the tile layers, in
## "Đồ họa: Mới": one picture under everybody, chandeliers above everybody, and the lamps of the
## corners. What the picture shows as standing in the room (chimney, kegs, stairs) gets a body, only
## while the picture is shown. The tile layers stay for the outer walls' collision.
## D7.1: one picture and one set of lamps for each level of the Hearth Flame, from a cold dark hall with
## its chandeliers out to a golden one. Nothing with a body moves from one level to the next.

const FOLDER: String = "res://assets/environments/tavern/"
## Level 5 keeps the name of the one picture there was before D7.1. [floor and walls, overhead]
const PICTURES: Array[Array] = [
	["env_tavern_hall_1.png", "env_tavern_hall_front_1.png"],
	["env_tavern_hall_2.png", "env_tavern_hall_front_2.png"],
	["env_tavern_hall_3.png", "env_tavern_hall_front_3.png"],
	["env_tavern_hall_4.png", "env_tavern_hall_front_4.png"],
	["env_tavern_hall.png", "env_tavern_hall_front.png"],
	["env_tavern_hall_6.png", "env_tavern_hall_front_6.png"],
	["env_tavern_hall_7.png", "env_tavern_hall_front_7.png"],
	["env_tavern_hall_8.png", "env_tavern_hall_front_8.png"],
]
const STRINGS: String = "env_tavern_strings.png"
const STRINGS_FROM: int = 7
## How long the old hall takes to become the new one when the fire is fed.
const CHANGES_IN: float = 1.4
## Over people, under effects and warnings (like the Mine's foreground).
const Z_FRONT: int = 3
## Painted things nobody walks through.
const SOLIDS: Array[Rect2] = [
	Rect2(576, 16, 66, 66),    # chimney breast
	Rect2(94, 16, 76, 54),     # kegs behind the counter
	Rect2(16, 120, 42, 104),   # stairs to the rooms
	Rect2(16, 16, 736, 24),    # the north wall is taller than one tile
]
## [place, colour, radius, energy at each level, flickers]
const LAMPS: Array = [
	[Vector2(608, 104), Color(1.0, 0.58, 0.28), 160.0, [0.42, 0.46, 0.5, 0.52, 0.53, 0.54, 0.55, 0.6], true],  # the hearth
	[Vector2(520, 96), Color(1.0, 0.66, 0.36), 84.0, [0.4, 0.45, 0.5, 0.5, 0.5, 0.5, 0.5, 0.55], true],
	[Vector2(592, 384), Color(1.0, 0.46, 0.22), 88.0, [0.0, 0.5, 0.6, 0.6, 0.6, 0.6, 0.6, 0.65], true],  # the forge comes with level 2
	[Vector2(306, 200), Color(1.0, 0.78, 0.5), 120.0, [0.0, 0.7, 0.5, 0.45, 0.42, 0.45, 0.5, 0.62], true],
	[Vector2(486, 226), Color(1.0, 0.78, 0.5), 120.0, [0.0, 0.0, 0.5, 0.45, 0.42, 0.45, 0.5, 0.62], true],
	[Vector2(406, 60), Color(0.62, 0.8, 1.0), 70.0, [0.5, 0.45, 0.45, 0.45, 0.45, 0.45, 0.45, 0.45], false],
	[Vector2(38, 134), Color(1.0, 0.72, 0.42), 60.0, [0.0, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6], true],
	[Vector2(448, 456), Color(0.5, 0.66, 1.0), 74.0, [0.6, 0.55, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5], false],
	# What has to be found in the dark: the counter, and the rack beside the hatch.
	[Vector2(160, 108), Color(0.95, 0.82, 0.66), 70.0, [0.5, 0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], false],
	[Vector2(694, 392), Color(0.66, 0.78, 1.0), 72.0, [0.5, 0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], false],
	# The lantern strings, then the flame in the middle of the floor.
	[Vector2(170, 236), Color(1.0, 0.8, 0.5), 110.0, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.34, 0.4], true],
	[Vector2(620, 230), Color(1.0, 0.8, 0.5), 110.0, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.34, 0.4], true],
	[Vector2(200, 412), Color(1.0, 0.8, 0.5), 120.0, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.34, 0.4], true],
	[Vector2(384, 226), Color(1.0, 0.84, 0.46), 96.0, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3], true],
]
const HEARTH_LAMP: int = 0

var _bodies: Array[CollisionShape2D] = []
var _lamps: Array[PointLight2D] = []
var _time: float = 0.0
var _hall: Sprite2D = null
var _front: Sprite2D = null
var _strings: Sprite2D = null


func _ready() -> void:
	_hall = _picture(Level.Z_FLOOR)
	_front = _picture(Z_FRONT)
	_strings = _picture(Z_FRONT)
	Vfx.make_unshaded(_strings)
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
		light.set_meta(&"base", 0.0)
		light.set_meta(&"flickers", lamp[4])
		add_child(light)
		_lamps.append(light)
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: _apply_style())
	EventBus.hearth_level_changed.connect(_show_level.bind(true))
	EventBus.story_flag_set.connect(func(_flag: StringName) -> void: _set_lamps(GameState.hearth_level, 0.0))
	_apply_style()
	_show_level(GameState.hearth_level, false)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	for i: int in _lamps.size():
		if bool(_lamps[i].get_meta(&"flickers")):
			_lamps[i].energy = float(_lamps[i].get_meta(&"base")) * (1.0 + 0.06 * sin(_time * 6.7 + i * 1.9) + 0.05 * sin(_time * 12.3 + i))


## The picture of the hall at `level` (also for the scenes of the ending).
static func picture_path(level: int, overhead: bool = false) -> String:
	return FOLDER + str(PICTURES[clampi(level, 1, PICTURES.size()) - 1][1 if overhead else 0])


## The lamps burning now, brightest possible (for tests).
func total_light() -> float:
	var sum: float = 0.0
	for light: PointLight2D in _lamps:
		sum += float(light.get_meta(&"base"))
	return sum


func get_picture() -> Texture2D:
	return _hall.texture


## The hall of this level. `seen`: the player is watching, the old one fades into it.
func _show_level(level: int, seen: bool) -> void:
	for pair: Array in [[_hall, false], [_front, true]]:
		var sprite: Sprite2D = pair[0]
		var fresh: Texture2D = load(picture_path(level, pair[1])) as Texture2D
		if seen and is_inside_tree() and sprite.texture != null and sprite.texture != fresh:
			var before: Sprite2D = _picture(sprite.z_index)
			before.texture = sprite.texture
			var fade: Tween = create_tween()
			fade.tween_property(before, "modulate:a", 0.0, CHANGES_IN)
			fade.tween_callback(before.queue_free)
		sprite.texture = fresh
	_strings.visible = level >= STRINGS_FROM
	if _strings.visible and _strings.texture == null:
		_strings.texture = load(FOLDER + STRINGS) as Texture2D
	_set_lamps(level, CHANGES_IN if seen and is_inside_tree() else 0.0)


func _set_lamps(level: int, seconds: float) -> void:
	for i: int in _lamps.size():
		var light: PointLight2D = _lamps[i]
		var goal: float = float((LAMPS[i][3] as Array)[clampi(level, 1, PICTURES.size()) - 1])
		if i == HEARTH_LAMP and not GameState.is_hearth_lit():
			goal = 0.0
		var set_to: Callable = func(value: float) -> void:
			light.set_meta(&"base", value)
			light.energy = value
			light.visible = value > 0.0
		if seconds > 0.0:
			create_tween().tween_method(set_to, float(light.get_meta(&"base")), goal, seconds)
		else:
			set_to.call(goal)


func _picture(z: int) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.centered = false
	sprite.z_as_relative = false
	sprite.z_index = z
	add_child(sprite)
	return sprite


func _apply_style() -> void:
	var on: bool = ArtStyle.is_v2()
	visible = on
	for shape: CollisionShape2D in _bodies:
		shape.set_deferred(&"disabled", not on)
	for layer: String in ["Floor", "Walls"]:
		(get_parent().get_node(layer) as CanvasItem).visible = not on
