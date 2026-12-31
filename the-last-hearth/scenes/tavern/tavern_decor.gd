class_name TavernDecor
extends Node2D
## Art S3: the tavern's set dressing (bar shelf, rugs, barrels, chairs, windows, lamps...). Pure
## decoration: no collision, nothing interacts with it, so it can never block Maren, the
## customers or the staff (tests keep standing pieces away from every interaction spot). Shown
## only with "Đồ họa: Mới": the placeholder look has no art for it. Two instances: FLAT under
## FloorProps (rugs, wall pieces and their lights) and STANDING inside the y-sorted Entities.

enum Layer { FLAT, STANDING }

const ART: String = "res://assets/environments/tavern/decor/env_decor_%s.png"
## [name, centre, from which Hearth level, up to which] drawn flat (rugs on the floor, pieces hung on
## the wall). D7: the inn begins poor and mends with the fire: a piece shows from its level on.
const FLAT_ITEMS: Array = [
	[&"dust", Vector2(300, 398), 1, 1],
	[&"dust", Vector2(640, 232), 1, 2],
	[&"dust", Vector2(150, 246), 1, 2],
	[&"cobweb", Vector2(31, 52), 1, 2],
	[&"cobweb_right", Vector2(737, 52), 1, 1],
	[&"window", Vector2(256, 17), 1, 99],
	[&"window", Vector2(334, 17), 1, 99],
	[&"window", Vector2(44, 17), 1, 99],
	[&"bare_shelf", Vector2(160, 20), 1, 1],
	[&"bare_dish_shelf", Vector2(480, 20), 1, 2],
	[&"boards", Vector2(44, 16), 1, 1],
	[&"boards", Vector2(334, 16), 1, 2],
	[&"wall_lantern", Vector2(306, 16), 2, 99],
	[&"wall_lantern", Vector2(728, 16), 2, 99],
	[&"garlic_string", Vector2(446, 22), 2, 99],
	[&"bar_shelf", Vector2(160, 20), 2, 99],
	[&"herb_string", Vector2(462, 18), 3, 99],
	[&"painting", Vector2(86, 18), 3, 99],
	[&"dish_shelf", Vector2(480, 20), 3, 99],
	[&"antlers", Vector2(690, 16), 4, 99],
	[&"curtain", Vector2(256, 18), 4, 99],
	[&"curtain", Vector2(334, 18), 4, 99],
	[&"curtain", Vector2(44, 18), 4, 99],
	[&"pennants", Vector2(295, 40), 4, 99],
	[&"runner", Vector2(448, 397), 5, 99],
	[&"copper_pans", Vector2(480, 42), 5, 99],
	[&"wreath", Vector2(225, 20), 5, 99],
	[&"tapestry", Vector2(660, 24), 6, 99],
	[&"carving", Vector2(160, 42), 6, 99],
	[&"wall_lantern", Vector2(210, 18), 7, 99],
	[&"wall_lantern", Vector2(360, 18), 7, 99],
	[&"wall_lantern", Vector2(450, 18), 7, 99],
	[&"wall_lantern", Vector2(570, 18), 7, 99],
	[&"gold_flame", Vector2(609, 20), 8, 99],
]
## Over the window glass (TavernDayNight).
const OVER_GLASS: Array[StringName] = [&"boards", &"curtain"]
## [name, foot position, lift, from level, up to level] y-sorted with people; `lift` raises the art off
## its foot (a candle standing on a table top).
const STANDING_ITEMS: Array = [
	# Drawn over the Counter's table art (Counter at 160, 120): the bar front.
	[&"bar_counter", Vector2(160, 121), 0.0, 1, 99],
	[&"barrel", Vector2(36, 60), 0.0, 1, 99],
	[&"barrel", Vector2(54, 64), 0.0, 1, 99],
	[&"crate", Vector2(78, 62), 0.0, 1, 99],
	[&"bucket", Vector2(258, 244), 0.0, 1, 2],
	[&"chair_down", Vector2(224, 294), 0.0, 2, 99],
	[&"chair_up", Vector2(224, 340), 0.0, 1, 99],
	[&"chair_down", Vector2(384, 294), 0.0, 1, 99],
	[&"chair_up", Vector2(384, 340), 0.0, 2, 99],
	[&"chair_down", Vector2(112, 370), 0.0, 2, 99],
	[&"chair_up", Vector2(112, 416), 0.0, 2, 99],
	[&"chair_down", Vector2(248, 394), 0.0, 1, 99],
	[&"chair_up", Vector2(248, 440), 0.0, 2, 99],
	[&"chair_down", Vector2(700, 236), 0.0, 1, 99],
	[&"chair_up", Vector2(700, 282), 0.0, 2, 99],
	# The guests' own seats (Customer nodes; y a hair behind them).
	[&"stool", Vector2(412, 321), 0.0, 1, 99],
	[&"stool", Vector2(252, 321), 0.0, 1, 99],
	[&"stool", Vector2(196, 321), 0.0, 2, 99],
	[&"stool", Vector2(196, 129), 0.0, 2, 99],
	[&"stool", Vector2(672, 263), 0.0, 2, 99],
	[&"bench", Vector2(256, 155), 0.0, 1, 99],
	[&"bench", Vector2(332, 127), 0.0, 2, 99],
	[&"bench", Vector2(574, 269), 0.0, 2, 99],
	# Over the tables nobody needs yet (a sheet comes off when somebody sits down there).
	[&"dust_sheet", Vector2(112, 397.1), -1.0, 1, 1],
	[&"dust_sheet", Vector2(248, 421.1), -1.0, 1, 1],
	[&"dust_sheet", Vector2(700, 263.1), -1.0, 1, 1],
	[&"tablecloth", Vector2(224, 320.2), 8.0, 3, 99],
	[&"tablecloth", Vector2(384, 320.2), 8.0, 3, 99],
	[&"tablecloth", Vector2(112, 396.2), 8.0, 4, 99],
	[&"tablecloth", Vector2(248, 420.2), 8.0, 4, 99],
	[&"tablecloth", Vector2(700, 262.2), 8.0, 4, 99],
	[&"candle", Vector2(224, 320.5), 18.0, 2, 99],
	[&"candle", Vector2(384, 320.5), 18.0, 2, 99],
	[&"candle", Vector2(120, 397), 13.0, 2, 99],
	[&"candle", Vector2(240, 421), 13.0, 2, 99],
	[&"candle", Vector2(708, 263), 13.0, 2, 99],
	[&"flowers", Vector2(150, 122), 25.0, 5, 99],
	[&"flowers", Vector2(104, 396.5), 14.0, 5, 99],
	[&"flowers", Vector2(257, 420.5), 14.0, 5, 99],
	[&"plant", Vector2(228, 56), 0.0, 5, 99],
	[&"plant", Vector2(742, 232), 0.0, 5, 99],
	[&"candelabra", Vector2(743, 180), 0.0, 6, 99],
	[&"candelabra", Vector2(366, 60), 0.0, 6, 99],
	[&"barrel", Vector2(30, 452), 0.0, 1, 99],
	[&"sack", Vector2(50, 458), 0.0, 1, 99],
	[&"crate", Vector2(28, 434), 0.0, 1, 99],
	[&"sack", Vector2(742, 456), 0.0, 1, 99],
	[&"sack", Vector2(724, 460), 0.0, 1, 99],
	[&"barrel", Vector2(744, 438), 0.0, 1, 99],
	[&"crate", Vector2(70, 460), 0.0, 1, 99],
	[&"crate", Vector2(620, 458), 0.0, 1, 99],
	[&"sack", Vector2(640, 462), 0.0, 1, 99],
	[&"barrel", Vector2(32, 320), 0.0, 1, 99],
	[&"crate", Vector2(744, 312), 0.0, 1, 99],
	[&"barrel", Vector2(742, 330), 0.0, 1, 99],
]
const FROM_LEVEL: StringName = &"from_level"
const UP_TO_LEVEL: StringName = &"up_to_level"
## A piece that is new today comes in with a little light.
const APPEARS_IN: float = 0.9
const SHEET: StringName = &"dust_sheet"
const SHEET_REACH: float = 44.0
## Cold night light through the windows against the warm fire; small warm pools round lamps.
const COLD_LIGHT: Color = Color(0.55, 0.72, 1.0)
const WARM_LIGHT: Color = Color(1.0, 0.72, 0.42)

@export var layer: Layer = Layer.FLAT

## Where people sit today (TavernFolk): no sheet lies on their table.
var _in_use: Array[Vector2] = []


func _ready() -> void:
	add_to_group(&"tavern_decor")
	if layer == Layer.STANDING:
		y_sort_enabled = true
	_build()
	_apply_style(ArtStyle.use_new)
	_fit_level(GameState.hearth_level, false)
	EventBus.art_style_changed.connect(_apply_style)
	EventBus.hearth_level_changed.connect(_fit_level.bind(true))


## Planks are still nailed over the window at `at`.
static func is_boarded(at: Vector2) -> bool:
	for item: Array in FLAT_ITEMS:
		if item[0] == &"boards" and absf((item[1] as Vector2).x - at.x) < 4.0:
			return GameState.hearth_level <= int(item[3])
	return false


## Somebody sits at these places: the sheets come off those tables.
func use_places(places: Array[Vector2]) -> void:
	_in_use = places
	_fit_level(GameState.hearth_level, false)


## Every decoration piece placed by this node (for tests).
func get_pieces() -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	for child: Node in get_children():
		if child is Sprite2D:
			out.append(child as Sprite2D)
	return out


## The lights it hung up (TavernDayNight turns them).
func get_lights() -> Array[PointLight2D]:
	var out: Array[PointLight2D] = []
	for child: Node in get_children():
		if child is PointLight2D:
			out.append(child as PointLight2D)
	return out


func _build() -> void:
	if layer == Layer.FLAT:
		for item: Array in FLAT_ITEMS:
			var sprite: Sprite2D = _piece(item[0], item[1], item[2], item[3])
			if item[0] in OVER_GLASS:
				sprite.z_as_relative = false
				sprite.z_index = Level.Z_FLOOR + 2
			if item[0] == &"window":
				_light(sprite, item[1] + Vector2(0, 40), COLD_LIGHT, 72.0, 0.85)
			elif item[0] == &"wall_lantern":
				_light(sprite, item[1] + Vector2(0, 6), WARM_LIGHT, 44.0, 0.7)
	else:
		for item: Array in STANDING_ITEMS:
			var sprite: Sprite2D = _piece(item[0], item[1], item[3], item[4])
			# The foot is the node position, so y-sorting puts Maren in front or behind correctly.
			sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.5 - float(item[2]))
			if item[0] == &"candle":
				_light(sprite, item[1] + Vector2(0, -float(item[2]) - 8.0), WARM_LIGHT, 26.0, 0.6)
			elif item[0] == &"candelabra":
				_light(sprite, item[1] + Vector2(0, -34), WARM_LIGHT, 52.0, 0.7)


## Shows what belongs to this Hearth level. `seen`: the player is watching, new pieces glow in.
func _fit_level(level: int, seen: bool) -> void:
	for sprite: Sprite2D in get_pieces():
		var on: bool = level >= int(sprite.get_meta(FROM_LEVEL)) and level <= int(sprite.get_meta(UP_TO_LEVEL))
		if on and sprite.get_meta(&"id") == SHEET:
			on = not _in_use.any(func(at: Vector2) -> bool: return at.distance_to(sprite.position) < SHEET_REACH)
		if on and not sprite.visible and seen and is_inside_tree():
			sprite.modulate = Color(2.2, 1.7, 1.1, 0.0)
			create_tween().tween_property(sprite, "modulate", Color.WHITE, APPEARS_IN)
		sprite.visible = on
	for light: PointLight2D in get_lights():
		var piece: Sprite2D = light.get_meta(&"piece") as Sprite2D
		light.visible = piece.visible and not (String(piece.name).begins_with("Window") and is_boarded(piece.position))


func _piece(id: StringName, at: Vector2, from_level: int, up_to_level: int) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.flip_h = String(id).ends_with("_right")
	sprite.texture = load(ART % String(id).trim_suffix("_right")) as Texture2D
	sprite.set_meta(&"id", id)
	sprite.set_meta(FROM_LEVEL, from_level)
	sprite.set_meta(UP_TO_LEVEL, up_to_level)
	if sprite.texture == null:
		push_error("TavernDecor: no art for %s." % id)
	sprite.name = String(id).to_pascal_case()
	sprite.position = at
	add_child(sprite)
	return sprite


func _light(piece: Sprite2D, at: Vector2, color: Color, radius: float, energy: float) -> void:
	var light: PointLight2D = PointLight2D.new()
	light.texture = Vfx.light_texture()
	light.texture_scale = radius / 32.0
	light.color = color
	light.energy = energy
	light.position = at
	light.set_meta(&"piece", piece)
	add_child(light)


func _apply_style(on: bool) -> void:
	visible = on
