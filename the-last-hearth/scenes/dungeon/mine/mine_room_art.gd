class_name MineRoomArt
extends Node2D
## D1 (F3), D2 for the forest: shows the painted rooms of an area (tools/pixel_art/paint_mine_rooms.py,
## paint_forest_rooms.py) instead of the tile layers in "Đồ họa: Mới": one picture per room under everybody, solid things sorted with Maren, a
## dark foreground above everybody, and the room's own lamps. The tile layers stay for collision.

## Area name, room, "" or "_front".
const DIR: String = "res://assets/environments/%s/rooms/env_%s_room_%s%s.png"
const SOLID: String = "res://assets/environments/%s/solids/env_%s_solid_%s_%sx%s_%d.png"
const WHEEL: String = "res://assets/environments/mine/solids/env_mine_waterwheel.png"
const WHEEL_FRAMES: int = 8
const WHEEL_FPS: float = 7.0
const TILE: float = 16.0
## Over the fog and the creatures, under effects and warnings.
const Z_FRONT: int = 3
## Rows shown past a room on a taller screen (px).
const EDGE: float = 28.0
## Colour and energy of each kind of light in rooms.py.
const LIGHTS: Dictionary[String, Color] = {
	"warm": Color("ffb35c"), "cold": Color("8fb8d9"), "ember": Color("ff7a3a"),
	"moss": Color("9fd67a"), "day": Color("dcecff"), "soul": Color("8fe8ff"),
	"amber": Color("ff9a3c"), "moon": Color("d9e4f2"),
}
const ENERGY: Dictionary[String, float] = {"warm": 0.85, "cold": 0.6, "ember": 0.95, "moss": 0.7, "day": 0.9, "soul": 0.75, "amber": 0.8, "moon": 0.42}
## Dust in the light, drops, embers: how the air of each kind of light moves.
const MOTES: Dictionary[String, int] = {"day": 10, "ember": 9, "moss": 9, "soul": 8, "warm": 0, "cold": 5, "amber": 7, "moon": 10}

## "mine", "forest" or "ruins": the folder and the prefix of its pictures.
var area: String = "mine"

var _level: RoomDungeon = null
var _pictures: Array[CanvasItem] = []
var _room_lights: Array[Node2D] = []
var _lamps: Array[PointLight2D] = []
var _wheel: Sprite2D = null
var _time: float = 0.0


static func has_picture(room_id: StringName, of_area: String = "mine") -> bool:
	return ResourceLoader.exists(DIR % [of_area, of_area, _file_of(room_id), ""])


static func _file_of(room_id: StringName) -> String:
	return String(room_id).to_lower().replace("-", "_")


func setup(level: RoomDungeon, floor_number: int, of_area: String = "mine") -> void:
	area = of_area
	name = "MineRoomArt"
	_level = level
	for room: Dictionary in level.rooms:
		_add_room(room, floor_number)


## D6.1: a 16:10 screen sees a little past the room. Where no other room is, its rock (or trees) goes on:
## the outer rows once more, turned over. The picture of a neighbour lies on top of it.
func _add_edges(back: Sprite2D) -> void:
	if back.texture == null:
		return
	var room: Vector2 = back.texture.get_size()
	for top: bool in [true, false]:
		var edge: Sprite2D = Sprite2D.new()
		edge.name = "Edge_%s" % ("top" if top else "bottom")
		edge.texture = back.texture
		edge.centered = false
		edge.region_enabled = true
		edge.region_rect = Rect2(0.0, 0.0 if top else room.y - EDGE, room.x, EDGE)
		edge.flip_v = true
		edge.texture_filter = back.texture_filter
		edge.position = back.position + Vector2(0.0, -EDGE if top else room.y)
		edge.z_as_relative = false
		edge.z_index = back.z_index - 1
		add_child(edge)
		_pictures.append(edge)


func _ready() -> void:
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: _apply_style())
	_apply_style()


func _add_room(room: Dictionary, floor_number: int) -> void:
	var file: String = _file_of(room["id"])
	var at: Vector2 = (room["rect"] as Rect2).position
	var back: Sprite2D = _sprite(DIR % [area, area, file, ""], at)
	back.z_as_relative = false
	back.z_index = Level.Z_FLOOR
	add_child(back)
	_pictures.append(back)
	_add_edges(back)
	var front: Sprite2D = _sprite(DIR % [area, area, file, "_front"], at)
	front.z_as_relative = false
	front.z_index = Z_FRONT
	front.modulate.a = 0.92
	add_child(front)
	_pictures.append(front)
	for text: String in room["solids"] as PackedStringArray:
		var part: PackedStringArray = text.split(" ")
		var solid: Sprite2D = _sprite(SOLID % [area, area, part[0], part[3], part[4], floor_number], Vector2.ZERO)
		solid.name = "Solid_%s_%s_%s" % [part[0], part[1], part[2]]
		# Its foot is the lower edge of its footprint: Maren behind it is behind it.
		# A tree is wider than its trunk.
		var over: float = ((solid.texture.get_width() if solid.texture != null else 0) - float(part[3]) * TILE) * 0.5
		solid.position = at + Vector2(float(part[1]) * TILE - over, (float(part[2]) + float(part[4])) * TILE)
		solid.offset = Vector2(0, 4.0 - solid.texture.get_height()) if solid.texture != null else Vector2.ZERO
		_level.get_node("%Entities").add_child(solid)
		_pictures.append(solid)
	var lights: Node2D = Node2D.new()
	lights.position = at
	lights.name = "Lights_%s" % file
	add_child(lights)
	_room_lights.append(lights)
	for text: String in room["lights"] as PackedStringArray:
		var part: PackedStringArray = text.split(" ")
		_add_light(lights, part[0], Vector2(float(part[1]) + 0.5, float(part[2]) + 0.5) * TILE, float(part[3]))
	var land: PackedStringArray = String(room["landmark"]).split(" ")
	if land[0] == "waterwheel":
		_wheel = _sprite(WHEEL, at + Vector2(float(land[1]) + float(land[3]) * 0.5, float(land[2]) + 0.6) * TILE)
		_wheel.centered = true
		_wheel.hframes = WHEEL_FRAMES
		_wheel.z_as_relative = false
		_wheel.z_index = Level.Z_FLOOR
		add_child(_wheel)
		_pictures.append(_wheel)


func _sprite(path: String, at: Vector2) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.centered = false
	sprite.position = at
	if ResourceLoader.exists(path):
		sprite.texture = load(path) as Texture2D
	else:
		push_error("MineRoomArt: missing picture %s (run the area's tools/pixel_art/paint_*_rooms.py)." % path)
	return sprite


func _add_light(parent: Node2D, kind: String, at: Vector2, radius: float) -> void:
	var light: PointLight2D = PointLight2D.new()
	light.texture = Vfx.light_texture()
	light.texture_scale = radius / 32.0
	light.color = LIGHTS[kind]
	light.energy = ENERGY[kind]
	light.position = at
	light.set_meta(&"base", ENERGY[kind])
	light.set_meta(&"flickers", kind in ["warm", "ember"])
	parent.add_child(light)
	_lamps.append(light)
	if MOTES[kind] > 0:
		parent.add_child(_motes(kind, at, radius))


func _motes(kind: String, at: Vector2, radius: float) -> CPUParticles2D:
	var motes: CPUParticles2D = CPUParticles2D.new()
	motes.position = at
	motes.amount = MOTES[kind]
	motes.lifetime = 4.0
	motes.preprocess = 4.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(radius * 0.45, radius * 0.25)
	motes.gravity = Vector2.ZERO
	motes.direction = Vector2.DOWN if kind in ["day", "cold", "moon"] else Vector2.UP
	motes.spread = 30.0
	motes.initial_velocity_min = 4.0
	motes.initial_velocity_max = 13.0
	motes.scale_amount_min = 1.0
	motes.scale_amount_max = 1.0 if kind != "moss" else 2.0
	var fade: Gradient = Gradient.new()
	var colour: Color = LIGHTS[kind].lightened(0.25)
	fade.set_color(0, Color(colour, 0.0))
	fade.add_point(0.3, Color(colour, 0.8))
	fade.set_color(fade.get_point_count() - 1, Color(colour, 0.0))
	motes.color_ramp = fade
	motes.z_index = 1
	Vfx.make_unshaded(motes)
	return motes


func _apply_style() -> void:
	var on: bool = ArtStyle.is_v2()
	visible = on
	for picture: CanvasItem in _pictures:
		if is_instance_valid(picture):
			picture.visible = on
	(_level.get_node("%Floor") as CanvasItem).visible = not on
	(_level.get_node("%Walls") as CanvasItem).visible = not on


## Only the lamps of the room Maren is in and of the one she just left are lit.
func show_lights(now: int, before: int = -1) -> void:
	for i: int in _room_lights.size():
		_room_lights[i].visible = i == now or i == before


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _wheel != null:
		_wheel.frame = int(_time * WHEEL_FPS) % WHEEL_FRAMES
	for i: int in _lamps.size():
		var lamp: PointLight2D = _lamps[i]
		if lamp.is_visible_in_tree() and bool(lamp.get_meta(&"flickers")):
			lamp.energy = float(lamp.get_meta(&"base")) * (1.0 + 0.07 * sin(_time * 7.3 + i * 1.7) + 0.05 * sin(_time * 13.1 + i))
