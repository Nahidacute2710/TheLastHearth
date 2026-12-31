class_name TavernDayNight
extends Node2D
## D5: the tavern by day and in the evening (TavernNight). By day a grey, ash-coloured light falls
## through the windows on the boards and the lamps are low. Once the last guest is served the panes go
## dark, the light on the floor turns to a little moon, every flame in the room is brighter and the
## corners are left to the dark. Only light and glass: nothing here can be touched or stands in the way.
## Glides over when the evening falls in front of the player; is simply there when she comes in.

const FALLS_IN: float = 5.0
const LOOK_EVERY: float = 0.3
## The room itself (SceneLight ambient), at each level of the Hearth Flame: cold and dim at first, then
## warmer and lighter with every level (D7.1) 🧪.
const DAY_ROOM: Array[Color] = [
	Color(0.62, 0.66, 0.80), Color(0.74, 0.72, 0.76), Color(0.88, 0.81, 0.75), Color(0.95, 0.87, 0.78),
	Color(0.97, 0.89, 0.79), Color(1.0, 0.91, 0.79), Color(1.03, 0.93, 0.79), Color(1.1, 0.98, 0.82),
]
const NIGHT_ROOM: Array[Color] = [
	Color(0.45, 0.48, 0.62), Color(0.53, 0.49, 0.56), Color(0.58, 0.49, 0.54), Color(0.61, 0.51, 0.54),
	Color(0.62, 0.52, 0.53), Color(0.65, 0.54, 0.53), Color(0.69, 0.57, 0.53), Color(0.76, 0.62, 0.54),
]
const DAY_LIGHT: Color = Color(0.94, 0.92, 0.84)
const NIGHT_LIGHT: Color = Color(0.46, 0.6, 1.0)
const DAY_GLASS: Color = Color(0.68, 0.68, 0.63)
const NIGHT_GLASS: Color = Color(0.07, 0.09, 0.19)
## How strong the lamps burn by day and in the evening (1 = as they were built).
const LAMP_DAY: float = 0.7
const LAMP_NIGHT: float = 1.3
## Two panes of a window, from its centre (env_decor_window.png).
const PANES: Array[Rect2] = [Rect2(-10, -9, 9, 16), Rect2(1, -9, 9, 16)]
const BAR_Y: float = -2.0
## The patch of light a window throws on the boards: where it begins and ends below the window.
const PATCH_TOP: float = 34.0
const PATCH_LONG: float = 62.0

## 0 = day, 1 = evening.
var share: float = 0.0

var _goal: float = 0.0
## Follows the Hearth level; between two whole numbers while the hall changes.
var _warmth: float = 1.0
var _look_in: float = 0.0
var _time: float = 0.0
var _windows: Array[Vector2] = []
var _sky: Array[PointLight2D] = []
var _flames: Array[PointLight2D] = []


func _ready() -> void:
	name = "DayNight"
	z_as_relative = false
	z_index = Level.Z_FLOOR + 1
	Vfx.make_unshaded(self)
	for item: Array in TavernDecor.FLAT_ITEMS:
		if item[0] == &"window":
			_windows.append(item[1])
	EventBus.art_style_changed.connect(func(_on: bool) -> void: _apply())
	EventBus.hearth_level_changed.connect(_on_level_changed)
	_begin.call_deferred()


func _begin() -> void:
	for decor: Node in get_parent().find_children("*", "TavernDecor", true, false):
		for light: PointLight2D in (decor as TavernDecor).get_lights():
			(_sky if light.color == TavernDecor.COLD_LIGHT else _flames).append(light)
	for light: PointLight2D in _sky + _flames:
		light.set_meta(&"built", light.energy)
	_warmth = GameState.hearth_level
	share = 1.0 if TavernNight.is_night() else 0.0
	_goal = share
	_apply()


## The light of the room at `level` (between two levels too), by day (0) to evening (1).
static func room_light(level: float, evening: float) -> Color:
	var at: float = clampf(level - 1.0, 0.0, DAY_ROOM.size() - 1.0)
	var low: int = floori(at)
	var high: int = mini(low + 1, DAY_ROOM.size() - 1)
	return DAY_ROOM[low].lerp(DAY_ROOM[high], at - low).lerp(NIGHT_ROOM[low].lerp(NIGHT_ROOM[high], at - low), evening)


func _on_level_changed(level: int) -> void:
	create_tween().tween_method(func(value: float) -> void:
		_warmth = value
		_apply(), _warmth, float(level), TavernHallArt.CHANGES_IN)


func is_dark() -> bool:
	return share >= 1.0


func _process(delta: float) -> void:
	_time += delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_goal = 1.0 if TavernNight.is_night() else 0.0
	if share != _goal:
		share = move_toward(share, _goal, delta / FALLS_IN)
		_apply()
	if share > 0.0:
		for i: int in _flames.size():
			if is_instance_valid(_flames[i]):
				_flames[i].energy = _flame(i) * (1.0 + 0.07 * share * sin(_time * 7.3 + i * 2.1))


func _flame(index: int) -> float:
	return float(_flames[index].get_meta(&"built")) * lerpf(LAMP_DAY, LAMP_NIGHT, share)


func _apply() -> void:
	visible = ArtStyle.is_v2()
	if SceneLight.current != null and is_instance_valid(SceneLight.current) and SceneLight.current.place == SceneLight.Place.TAVERN:
		SceneLight.current.room_ambient = room_light(_warmth, share)
		SceneLight.current.refresh()
	for light: PointLight2D in _sky:
		light.color = DAY_LIGHT.lerp(NIGHT_LIGHT, share)
		light.energy = float(light.get_meta(&"built")) * lerpf(0.75, 0.5, share)
	for i: int in _flames.size():
		_flames[i].energy = _flame(i)
	queue_redraw()


func _draw() -> void:
	var glass: Color = DAY_GLASS.lerp(NIGHT_GLASS, share)
	var pool: Color = DAY_LIGHT.lerp(NIGHT_LIGHT, share)
	for window: Vector2 in _windows:
		if TavernDecor.is_boarded(window):
			continue
		for pane: Rect2 in PANES:
			var at: Rect2 = Rect2(pane.position + window, pane.size)
			draw_rect(at, glass)
			# Hills of ash against the sky; by night only their edge.
			draw_rect(Rect2(at.position + Vector2(0, 11), Vector2(at.size.x, 5)), glass.darkened(0.3))
			draw_rect(Rect2(at.position, Vector2(at.size.x, 1)), glass.lightened(0.25))
			draw_rect(Rect2(at.position.x, window.y + BAR_Y, at.size.x, 1), Color("6b4330"))
			if share > 0.5:  # the room looks back out of the dark glass
				draw_rect(Rect2(at.position + Vector2(5, 8), Vector2(2, 2)), Color(1.0, 0.66, 0.3, 0.8 * (share - 0.5) * 2.0))
			# Its light on the boards, leaning away from the wall.
			var left: float = pane.position.x + window.x
			var patch: PackedVector2Array = [Vector2(left, PATCH_TOP), Vector2(left + 9, PATCH_TOP), Vector2(left + 27, PATCH_TOP + PATCH_LONG), Vector2(left + 13, PATCH_TOP + PATCH_LONG)]
			var strong: Color = Color(pool, lerpf(0.2, 0.1, share))
			draw_polygon(patch, [strong, strong, Color(pool, 0.0), Color(pool, 0.0)])
