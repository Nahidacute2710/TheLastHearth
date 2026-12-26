class_name TavernDecor
extends Node2D
## Art S3: the tavern's set dressing (bar shelf, rugs, barrels, chairs, windows, lamps...). Pure
## decoration: no collision, nothing interacts with it, so it can never block Maren, the
## customers or the staff (tests keep standing pieces away from every interaction spot). Shown
## only with "Đồ họa: Mới": the placeholder look has no art for it. Two instances: FLAT under
## FloorProps (rugs, wall pieces and their lights) and STANDING inside the y-sorted Entities.

enum Layer { FLAT, STANDING }

const ART: String = "res://assets/environments/tavern/decor/env_decor_%s.png"
## [name, centre] drawn flat (rugs on the floor, pieces hung on the top wall).
const FLAT_ITEMS: Array = [
	[&"bar_shelf", Vector2(160, 20)],
	[&"window", Vector2(256, 17)],
	[&"wall_lantern", Vector2(306, 16)],
	[&"window", Vector2(334, 17)],
	[&"herb_string", Vector2(462, 18)],
	[&"dish_shelf", Vector2(480, 20)],
	[&"antlers", Vector2(690, 16)],
	[&"wall_lantern", Vector2(728, 16)],
	[&"window", Vector2(44, 17)],
]
## [name, foot position, lift] y-sorted with people; `lift` raises the art off its foot (a candle
## standing on a table top).
const STANDING_ITEMS: Array = [
	# Drawn over the Counter's table art (Counter at 160, 120): the bar front.
	[&"bar_counter", Vector2(160, 121), 0.0],
	[&"barrel", Vector2(36, 60), 0.0],
	[&"barrel", Vector2(54, 64), 0.0],
	[&"crate", Vector2(78, 62), 0.0],
	[&"chair_down", Vector2(224, 294), 0.0],
	[&"chair_up", Vector2(224, 340), 0.0],
	[&"chair_down", Vector2(384, 294), 0.0],
	[&"chair_up", Vector2(384, 340), 0.0],
	[&"candle", Vector2(232, 321), 13.0],
	[&"candle", Vector2(392, 321), 13.0],
	[&"chair_down", Vector2(112, 370), 0.0],
	[&"chair_up", Vector2(112, 416), 0.0],
	[&"candle", Vector2(120, 397), 13.0],
	[&"chair_down", Vector2(248, 394), 0.0],
	[&"chair_up", Vector2(248, 440), 0.0],
	[&"candle", Vector2(240, 421), 13.0],
	[&"chair_down", Vector2(700, 236), 0.0],
	[&"chair_up", Vector2(700, 282), 0.0],
	[&"candle", Vector2(708, 263), 13.0],
	[&"barrel", Vector2(30, 452), 0.0],
	[&"sack", Vector2(50, 458), 0.0],
	[&"crate", Vector2(28, 434), 0.0],
	[&"sack", Vector2(742, 456), 0.0],
	[&"sack", Vector2(724, 460), 0.0],
	[&"barrel", Vector2(744, 438), 0.0],
	[&"crate", Vector2(70, 460), 0.0],
	[&"crate", Vector2(620, 458), 0.0],
	[&"sack", Vector2(640, 462), 0.0],
	[&"barrel", Vector2(32, 320), 0.0],
	[&"crate", Vector2(744, 312), 0.0],
	[&"barrel", Vector2(742, 330), 0.0],
]
## Cold night light through the windows against the warm fire; small warm pools round lamps.
const COLD_LIGHT: Color = Color(0.55, 0.72, 1.0)
const WARM_LIGHT: Color = Color(1.0, 0.72, 0.42)

@export var layer: Layer = Layer.FLAT


func _ready() -> void:
	if layer == Layer.STANDING:
		y_sort_enabled = true
	_build()
	_apply_style(ArtStyle.use_new)
	EventBus.art_style_changed.connect(_apply_style)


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
			var sprite: Sprite2D = _piece(item[0], item[1])
			if item[0] == &"window":
				_light(item[1] + Vector2(0, 40), COLD_LIGHT, 72.0, 0.85)
			elif item[0] == &"wall_lantern":
				_light(item[1] + Vector2(0, 6), WARM_LIGHT, 44.0, 0.7)
			sprite.z_index = 0
	else:
		for item: Array in STANDING_ITEMS:
			var sprite: Sprite2D = _piece(item[0], item[1])
			# The foot is the node position, so y-sorting puts Maren in front or behind correctly.
			sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.5 - float(item[2]))
			if item[0] == &"candle":
				_light(item[1] + Vector2(0, -float(item[2]) - 8.0), WARM_LIGHT, 26.0, 0.6)


func _piece(id: StringName, at: Vector2) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = load(ART % id) as Texture2D
	if sprite.texture == null:
		push_error("TavernDecor: no art for %s." % id)
	sprite.name = String(id).to_pascal_case()
	sprite.position = at
	add_child(sprite)
	return sprite


func _light(at: Vector2, color: Color, radius: float, energy: float) -> void:
	var light: PointLight2D = PointLight2D.new()
	light.texture = Vfx.light_texture()
	light.texture_scale = radius / 32.0
	light.color = color
	light.energy = energy
	light.position = at
	add_child(light)


func _apply_style(on: bool) -> void:
	visible = on
