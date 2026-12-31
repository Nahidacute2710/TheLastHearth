class_name FolkFigure
extends Node2D
## D3: someone Maren brought home, standing about in the tavern: breathes, no body, nothing to press.
## D4: may sit (the table hides the legs) and walks to another place when the part of the day changes.
## D7: walks round everybody (HallWalker), sits, talks with their hands and now and then does what only
## they do (their "habit" picture). Their name shows when Maren is next to them.

const NAME_RANGE: float = 34.0
const NAME_COLOR: Color = Color(1.0, 0.86, 0.6)
const FONT: Font = preload("res://resources/ui/fnt_hud.tres")
const PLAIN: Texture2D = preload("res://assets/characters/customers/chr_old_miner_placeholder.png")

var id: StringName = &""
var name_key: StringName = &""

const WALK_SPEED: float = 46.0
## Behind a table: a little lower, so the table top hides the lap.
const SEAT_DROP: float = 4.0
const HABIT_EVERY: Vector2 = Vector2(5.0, 12.0)
const HABIT_FOR: float = 3.4

var seated: bool = false
## Where they are or are walking to.
var place: Vector2 = Vector2.ZERO

var _near: bool = false
## The name lies over chairs and over Maren.
var _plate: Node2D = Node2D.new()
var _advice: Interactable = null
var _marker: NewMarker = null
var _walker: HallWalker = null
var _ends_left: bool = false
var _ends_seated: bool = false
var _leaves: bool = false
var _speaks: float = 0.0
var _habit_in: float = 0.0

static func make(who: StringName, title: StringName, frames: SpriteFrames, at: Vector2, faces_left: bool, sits: bool = false) -> FolkFigure:
	var figure: FolkFigure = FolkFigure.new()
	figure.id = who
	figure.name_key = title
	figure.name = String(who).to_pascal_case()
	figure.position = at
	figure.place = at
	var body: Sprite2D = Sprite2D.new()
	body.name = "Sprite"
	body.texture = PLAIN
	body.offset = Vector2(0, -16)
	body.flip_h = faces_left
	body.set_meta(ArtSwapper.META_FRAMES, frames)
	figure.add_child(body)
	figure.seated = sits
	body.position.y = SEAT_DROP if sits else 0.0
	return figure


func _init() -> void:
	_walker = HallWalker.new(self)
	_habit_in = randf_range(HABIT_EVERY.x, HABIT_EVERY.y)


func _ready() -> void:
	add_to_group(&"tavern_folk")
	_plate.name = "NamePlate"
	_plate.z_index = 2
	_plate.draw.connect(_draw_name)
	add_child(_plate)
	_pose()
	ArtSwapper.apply(sprite())


func sprite() -> Sprite2D:
	return get_node("Sprite") as Sprite2D


## D4: has something to say about the road (RoadAdvice): a sparkle, and E to hear it.
func wait_with_advice() -> void:
	if _advice != null:
		return
	_advice = WorldProp.make_interactable(self, 22.0, &"PROMPT_ADVICE")
	_marker = NewMarker.new()
	_marker.position = Vector2(0, -48)
	add_child(_marker)
	_marker.visible = true
	_advice.interacted.connect(func(_actor: Node2D) -> void:
		_advice.enabled = false
		_marker.visible = false
		EventBus.interactable_unavailable.emit(_advice)
		RoadAdvice.open_talk(name_key))


func get_advice() -> Interactable:
	return _advice


## Walks to `goal` (global), then sits or stands there.
func go(goal: Vector2, faces_left: bool, sits: bool) -> void:
	place = goal
	_ends_left = faces_left
	_ends_seated = sits
	_leaves = false
	seated = false
	sprite().position.y = 0.0
	_walker.go(goal)


## To `goal` (global), over `then`, and gone for today.
func leave(goal: Vector2, then: PackedVector2Array = []) -> void:
	go(goal, false, false)
	_walker.go(goal, then)
	_leaves = true


func is_walking() -> bool:
	return _walker.is_walking()


func is_leaving() -> bool:
	return _leaves


## Talks with their hands for a while.
func speak(seconds: float) -> void:
	_speaks = maxf(_speaks, seconds)


func _walk_speed() -> float:
	return WALK_SPEED


func _sitting_pose() -> StringName:
	return FolkPose.SIT


func _walk(delta: float) -> void:
	if not _walker.step(delta, _walk_speed()):
		return
	seated = _ends_seated
	sprite().flip_h = _ends_left
	if _leaves:
		queue_free()


func _pose() -> void:
	if is_walking():
		FolkPose.put(sprite(), FolkPose.STAND if _walker.waiting else FolkPose.WALK, _walker.heading)
	elif seated:
		FolkPose.put(sprite(), FolkPose.CHAT if _speaks > 0.0 else _sitting_pose())
	elif _speaks > 0.0:
		FolkPose.put(sprite(), FolkPose.TALK)
	else:
		FolkPose.put(sprite(), FolkPose.HABIT if _habit_in < 0.0 else FolkPose.STAND)


func _process(delta: float) -> void:
	if is_walking():
		_walk(delta)
	_speaks -= delta
	_habit_in -= delta
	if _habit_in < -HABIT_FOR:
		_habit_in = randf_range(HABIT_EVERY.x, HABIT_EVERY.y)
	_pose()
	var maren: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	var near: bool = maren != null and maren.global_position.distance_to(global_position) < NAME_RANGE
	if near != _near:
		_near = near
		_plate.queue_redraw()


func _draw_name() -> void:
	if not _near:
		return
	var text: String = tr(name_key)
	var width: float = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10).x
	var at: Vector2 = Vector2(roundf(-width * 0.5), 12.0)
	_plate.draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, 4, Color(0.05, 0.04, 0.06, 0.9))
	_plate.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, NAME_COLOR)
