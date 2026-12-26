class_name TavernAfter
extends Node2D
## D4: the tavern once the story is over (Ending.is_done()): stars in the windows where there was only
## ash, and Ysolde in her chair by the fire, a guest like any other. E sits with her for a moment: one
## line a day. She calls nobody by name and does not explain anything.

const FRAMES: SpriteFrames = preload("res://assets/characters/ysolde/chr_ysolde_v2_frames.tres")
const CHAIR: Texture2D = preload("res://assets/environments/tavern/decor/env_decor_chair_down.png")
const SEAT: Vector2 = Vector2(676, 124)
const LINES: int = 6
const LINE_TIME: float = 6.0
const VOICE: Color = Color(1.0, 0.88, 0.66)
## Middle of each window pane of the back wall (TavernDecor).
const WINDOWS: Array[Vector2] = [Vector2(256, 17), Vector2(334, 17), Vector2(44, 17)]
const STARS_EACH: int = 6
const PANE: Vector2 = Vector2(9, 8)

var keeper: AnimatedSprite2D = null

var _talk: Interactable = null
var _stars: Array[Vector3] = []
var _time: float = 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = Level.Z_FLOOR + 1
	Vfx.make_unshaded(self)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for window: Vector2 in WINDOWS:
		for i: int in STARS_EACH:
			_stars.append(Vector3(window.x + rng.randf_range(-PANE.x, PANE.x), window.y + rng.randf_range(-PANE.y, PANE.y), rng.randf() * TAU))
	GameState.world.changed.connect(_refresh.unbind(2))
	EventBus.skills_changed.connect(_refresh)  # also sent when a game is loaded or started
	_refresh.call_deferred()


func is_after() -> bool:
	return keeper != null


func _refresh() -> void:
	if Ending.is_done() == is_after():
		return
	queue_redraw()
	if not Ending.is_done():
		keeper.get_parent().queue_free()
		keeper = null
		return
	# Among the people of the hall, so whoever walks by is drawn before or behind her.
	var seat: Node2D = Node2D.new()
	seat.name = "Ysolde"
	seat.position = SEAT
	seat.add_to_group(&"ysolde")
	var chair: Sprite2D = Sprite2D.new()
	chair.texture = CHAIR
	chair.position = Vector2(0, -8)
	seat.add_child(chair)
	keeper = AnimatedSprite2D.new()
	keeper.sprite_frames = FRAMES
	keeper.offset = Vector2(0, -20)
	seat.add_child(keeper)
	keeper.play(&"sit")
	get_parent().add_child(seat)
	_talk = WorldProp.make_interactable(seat, 24.0, &"PROMPT_TALK_YSOLDE")
	_talk.interacted.connect(func(_actor: Node2D) -> void: speak())


## Today's line.
func line_key() -> StringName:
	return StringName("YSOLDE_TALK_%d" % (GameState.day % LINES + 1))


func speak() -> void:
	if keeper == null:
		return
	WorldText.over(keeper.get_parent() as Node2D, tr(line_key()), VOICE, LINE_TIME, false, 20.0)
	EventBus.sfx_requested.emit(&"warm_crackle")


func _process(delta: float) -> void:
	if not is_after():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if not is_after():
		return
	for window: Vector2 in WINDOWS:
		draw_rect(Rect2(window - PANE - Vector2.ONE, PANE * 2.0 + Vector2(2, 2)), Color(0.07, 0.1, 0.2))
		draw_line(window - Vector2(0, PANE.y), window + Vector2(0, PANE.y), Color("4a3428"), 1.0)
	for star: Vector3 in _stars:
		var shine: float = 0.55 + 0.45 * sin(_time * 1.3 + star.z)
		draw_rect(Rect2(Vector2(star.x, star.y).round(), Vector2.ONE), Color(0.86, 0.92, 1.0, shine))
