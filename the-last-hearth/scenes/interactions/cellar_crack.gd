class_name CellarCrack
extends Node2D
## The door to area 4, at the foot of the tavern's cellar stairs (CELLAR_DESIGN.md). E shows
## CellarPanel, which opens it once Ending.is_cellar_open(). Three states: nothing; CRACKED once the Hollow Celebrant fell (the
## stone splits and glows); a DOOR once Maren also read the warm wall of V5-14, the other side of it:
## the lamp hook and the flame-shaped lock show. The first evening after the Celebrant it wakes.

enum Look { NONE, CRACKED, DOOR }

const SEEN_WALL: StringName = &"seen_warm_wall"
const WOKE: StringName = &"cellar_woke"
const WAKE_DELAY: float = 1.6
const WAKE_TIME: float = 3.0
const POINTS: PackedVector2Array = [Vector2(-15, 3), Vector2(-9, -2), Vector2(-5, 2), Vector2(1, -3), Vector2(6, 1), Vector2(11, -2), Vector2(16, 2)]
const SLAB: Rect2 = Rect2(-22, -13, 44, 25)

var look: Look = Look.NONE
var _time: float = 0.0
## Seconds since it woke; negative while waiting to, INF when it does not wake tonight.
var _wake: float = INF
var _interactable: Interactable = null


func _ready() -> void:
	Vfx.make_emissive(self)
	_interactable = WorldProp.make_interactable(self, 18.0, &"PROMPT_CELLAR_CRACK")
	_interactable.interacted.connect(func(_actor: Node2D) -> void: EventBus.cellar_panel_requested.emit())
	LightPool.attach(self, Vector2.ZERO, 48.0, Vfx.FIRE_ORANGE, 0.35, is_open)
	LightPool.attach(self, Vector2.ZERO, 110.0, Vfx.FIRE_ORANGE, 0.45, func() -> bool: return look == Look.DOOR or _wake < WAKE_TIME)
	GameState.world.changed.connect(func(id: StringName, _value: int) -> void:
		if id == SEEN_WALL or id == GameState.CELEBRANT_FLAG:
			_refresh())
	EventBus.skills_changed.connect(_refresh)  # also sent when a game is loaded or started
	_refresh()


func is_open() -> bool:
	return look != Look.NONE


static func look_now() -> Look:
	if GameState.world.has(SEEN_WALL):
		return Look.DOOR
	return Look.CRACKED if GameState.world.has(GameState.CELEBRANT_FLAG) else Look.NONE


func _refresh() -> void:
	look = look_now()
	visible = is_open()
	_interactable.enabled = visible
	if not visible:
		EventBus.interactable_unavailable.emit(_interactable)
	elif GameState.world.has(GameState.CELEBRANT_FLAG) and not GameState.world.has(WOKE) and _wake == INF:
		_wake = -WAKE_DELAY


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _wake < WAKE_TIME:
		var before: float = _wake
		_wake += delta
		if before < 0.0 and _wake >= 0.0:
			_wake_up()
	queue_redraw()


## The first evening back: the stone splits with everybody in the room.
func _wake_up() -> void:
	GameState.world.set_flag(WOKE)
	EventBus.sfx_requested.emit(&"rock_fall")
	EventBus.sfx_requested.emit(&"name_whisper")
	EventBus.toast_requested.emit(tr(&"CELLAR_WOKE_NIGHT"))
	EventBus.maren_spoke.emit(tr(&"CELLAR_WOKE"), 5.0)
	if Vfx.enabled():
		Vfx.flash_light(get_parent(), global_position, Vfx.FIRE_ORANGE, 170.0, 1.4, 1.6)


func _draw() -> void:
	var flare: float = maxf(1.0 - _wake / WAKE_TIME, 0.0) if _wake >= 0.0 and _wake < WAKE_TIME else 0.0
	if _wake < 0.0:
		return
	var beat: float = 0.75 + 0.25 * sin(_time * 2.4) + flare
	if look == Look.DOOR:
		_draw_door(beat)
	draw_polyline(POINTS, Color(Vfx.EMBER_RED, 0.8), 5.0)
	draw_polyline(POINTS, Vfx.glow(Vfx.FIRE_ORANGE, 1.2 * beat), 3.0)
	draw_polyline(POINTS, Vfx.glow(Vfx.FIRE_YELLOW, 1.5 * beat), 1.0)
	draw_line(POINTS[2], Vector2(-7, 8), Vfx.FIRE_ORANGE, 1.0)
	draw_line(POINTS[4], Vector2(8, 7), Vfx.FIRE_ORANGE, 1.0)
	for i: int in 4 + int(flare * 12.0):
		var rise: float = fmod(_time * 0.5 + i * 0.27, 1.0)
		draw_rect(Rect2((Vector2(-12 + (i * 8) % 28, -rise * (18.0 + 26.0 * flare))).round(), Vector2.ONE), Color(Vfx.glow(Vfx.FIRE_YELLOW, 1.5), 1.0 - rise))


## A stone door laid in the floor: glowing seam, iron bands, the inn's lamp hook, the flame lock.
func _draw_door(beat: float) -> void:
	draw_rect(SLAB.grow(3.0), Color("17131c"))
	draw_rect(SLAB.grow(1.0), Vfx.glow(Vfx.FIRE_ORANGE, 0.9 * beat), false, 1.0)
	draw_rect(SLAB, Color("3d434c"))
	draw_rect(Rect2(SLAB.position, Vector2(SLAB.size.x, 2)), Color("5f6670"))
	for x: float in [-17.0, 14.0]:
		draw_rect(Rect2(x, SLAB.position.y, 3, SLAB.size.y), Color("262a33"))
		draw_rect(Rect2(x + 1, SLAB.position.y + 3, 1, 1), Color("9aa3ad"))
		draw_rect(Rect2(x + 1, SLAB.end.y - 4, 1, 1), Color("9aa3ad"))
	# The hook: the one over the tavern door, in the mine and in Vael.
	var hook: Color = Vfx.glow(Vfx.FIRE_YELLOW, 1.1 * beat)
	draw_line(Vector2(0, -11), Vector2(0, -7), hook, 1.0)
	draw_arc(Vector2(3, -7), 3.0, 0.0, PI, 8, hook, 1.0)
	# The lock.
	draw_colored_polygon(PackedVector2Array([Vector2(0, 3), Vector2(3, 7), Vector2(2, 10), Vector2(-2, 10), Vector2(-3, 7)]), Vfx.glow(Vfx.FIRE_CORE, 1.4 * beat))
