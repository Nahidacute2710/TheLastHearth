class_name CellarCrack
extends Node2D
## C6.5 (RUINS_DESIGN.md §9): after Maren read the warm wall of T3-12, the stone at the foot of the
## tavern's cellar stairs has split and glows orange. The door to area 4: for now it only opens the
## "not open yet" screen (CellarPanel). Hidden in every game that has not come that far.

const SEEN_WALL: StringName = &"seen_warm_wall"
const POINTS: PackedVector2Array = [Vector2(-15, 3), Vector2(-9, -2), Vector2(-5, 2), Vector2(1, -3), Vector2(6, 1), Vector2(11, -2), Vector2(16, 2)]

var _time: float = 0.0
var _interactable: Interactable = null


func _ready() -> void:
	Vfx.make_emissive(self)
	_interactable = WorldProp.make_interactable(self, 18.0, &"PROMPT_CELLAR_CRACK")
	_interactable.interacted.connect(func(_actor: Node2D) -> void: EventBus.cellar_panel_requested.emit())
	LightPool.attach(self, Vector2.ZERO, 48.0, Vfx.FIRE_ORANGE, 0.35, is_open)
	GameState.world.changed.connect(func(id: StringName, _value: int) -> void:
		if id == SEEN_WALL:
			_refresh())
	EventBus.skills_changed.connect(_refresh)  # also sent when a game is loaded or started
	_refresh()


func is_open() -> bool:
	return GameState.world.has(SEEN_WALL)


func _refresh() -> void:
	visible = is_open()
	_interactable.enabled = visible
	if not visible:
		EventBus.interactable_unavailable.emit(_interactable)


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var beat: float = 0.75 + 0.25 * sin(_time * 2.4)
	draw_polyline(POINTS, Color(Vfx.EMBER_RED, 0.8), 5.0)
	draw_polyline(POINTS, Vfx.glow(Vfx.FIRE_ORANGE, 1.2 * beat), 3.0)
	draw_polyline(POINTS, Vfx.glow(Vfx.FIRE_YELLOW, 1.5 * beat), 1.0)
	draw_line(POINTS[2], Vector2(-7, 8), Vfx.FIRE_ORANGE, 1.0)
	draw_line(POINTS[4], Vector2(8, 7), Vfx.FIRE_ORANGE, 1.0)
	for i: int in 4:
		var rise: float = fmod(_time * 0.5 + i * 0.27, 1.0)
		draw_rect(Rect2((Vector2(-12 + i * 8, -rise * 18.0)).round(), Vector2.ONE), Color(Vfx.glow(Vfx.FIRE_YELLOW, 1.5), 1.0 - rise))
