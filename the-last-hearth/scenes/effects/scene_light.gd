class_name SceneLight
extends CanvasModulate
## Phong cách v2 (A1 ánh sáng & không khí): the ambient light of a level. The Mine and the Forest
## are dark and cold, lit by fire (Maren's hip lantern, lanterns, furnaces, altars); the tavern is
## warm. Settings "Độ tối: Thường / Sáng hơn" lifts the ambient. Only with the v2 style (v1 and
## "Tạm" stay fully lit, as before).
## Attack reads never get worse: warning zones, glints and damage numbers are unshaded
## (Vfx.make_unshaded), so this modulate does not darken them. A boss SceneTint takes over the
## modulate while it lasts (its colour already includes this ambient).

enum Place { MINE, FOREST, TAVERN, RUINS }

## [normal, brighter] ambient per place 🧪.
const AMBIENT: Dictionary = {
	Place.MINE: [Color(0.44, 0.49, 0.64), Color(0.7, 0.74, 0.86)],  # +15 % after S1 review (🧪)
	# D2.1: a wood at dusk, not a cellar: trails and edges read before a lantern burns 🧪.
	Place.FOREST: [Color(0.64, 0.65, 0.72), Color(0.82, 0.83, 0.9)],
	# White stone under a dead sky: a little lighter than the Mine, colder than the Forest 🧪.
	Place.RUINS: [Color(0.68, 0.7, 0.79), Color(0.85, 0.85, 0.92)],
	Place.TAVERN: [Color(0.86, 0.74, 0.62), Color(0.96, 0.88, 0.8)],
}
## Maren's hip lantern: warm light of at least 96 px around her (owner's spec: ≥ 96 px).
const LANTERN_RADIUS: float = 104.0
const LANTERN_ENERGY: float = 0.95
const LANTERN_OFFSET: Vector2 = Vector2(5, -10)
const LANTERN_NAME: StringName = &"HipLantern"

static var current: SceneLight = null

var place: Place = Place.MINE

var _time: float = 0.0


static func refresh_current() -> void:
	if current != null and is_instance_valid(current):
		current.refresh()


## The ambient the level shows now (white when the v2 lighting is off).
static func ambient() -> Color:
	if current == null or not is_instance_valid(current) or not ArtStyle.is_v2():
		return Color.WHITE
	return current.ambient_color()


static func place_of(level: Node) -> Place:
	# By scene path, not by class: naming level classes here would pull level.gd (which preloads
	# pickup.tscn) into Vfx's dependency chain and break that preload in a cycle.
	var path: String = level.scene_file_path if level != null else ""
	if path.contains("forest"):
		return Place.FOREST
	if path.contains("ruins"):
		return Place.RUINS
	if path.contains("/tavern/"):
		return Place.TAVERN
	return Place.MINE


func _ready() -> void:
	name = "SceneLight"
	add_to_group(&"scene_light")
	current = self
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: refresh())
	refresh()
	_attach_lantern.call_deferred()


func _exit_tree() -> void:
	if current == self:
		current = null
		Vfx.set_emissive_boost(1.0)


func _process(delta: float) -> void:
	_time += delta
	var lantern: PointLight2D = _lantern()
	if lantern != null and lantern.visible:
		lantern.energy = LANTERN_ENERGY * (0.9 + 0.06 * sin(_time * 9.0) + 0.04 * sin(_time * 23.0 + 1.1))


func ambient_color() -> Color:
	return (AMBIENT[place] as Array)[1 if GameSettings.brighter_scenes else 0]


## Re-applies style, place and the brightness setting.
func refresh() -> void:
	var on: bool = ArtStyle.is_v2()
	var tinted: bool = SceneTint.current != null and is_instance_valid(SceneTint.current) and SceneTint.current.get_parent() == get_parent()
	visible = on and not tinted
	color = ambient_color() if on else Color.WHITE
	# Glowing pixels (eyes, flames, coal, cracks) must still read as lights in the dark.
	Vfx.set_emissive_boost(1.0 / maxf(color.get_luminance(), 0.3) if on else 1.0)
	var lantern: PointLight2D = _lantern()
	if lantern != null:
		lantern.visible = on


func _lantern() -> PointLight2D:
	var player: Node2D = _player()
	if player == null:
		return null
	return player.get_node_or_null(NodePath(LANTERN_NAME)) as PointLight2D


func _attach_lantern() -> void:
	var player: Node2D = _player()
	if player == null or _lantern() != null:
		return
	var light: PointLight2D = PointLight2D.new()
	light.name = LANTERN_NAME
	light.texture = Vfx.light_texture()
	light.texture_scale = LANTERN_RADIUS / 32.0
	light.color = Vfx.FIRE_ORANGE.lerp(Vfx.FIRE_YELLOW, 0.55)
	light.energy = LANTERN_ENERGY * (0.6 if place == Place.TAVERN else 1.0)
	light.position = LANTERN_OFFSET
	player.add_child(light)
	refresh()


func _player() -> Node2D:
	var level: Node = get_parent()
	if level == null or not level.has_method(&"get_player"):
		return null
	var player: Node2D = level.call(&"get_player") as Node2D
	return player if is_instance_valid(player) else null
