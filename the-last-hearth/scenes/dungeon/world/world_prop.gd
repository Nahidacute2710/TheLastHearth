class_name WorldProp
extends StaticBody2D
## Base of the fixed-floor props (C2): chests, gates, levers, notes, lift, stairs. Builds its own
## body and Interactable in code (placeholders drawn in _draw until VS-B) and keeps its lasting
## state in GameState.world under `flag_id`. Sub-classes override _use() and _draw().

const INTERACT_RADIUS: float = 18.0

## World flag saying this prop is done for good (chest opened, door unbolted...). &"" = none.
@export var flag_id: StringName = &""
## Solid size (px, centred); zero = no body (walk over it).
@export var body_size: Vector2 = Vector2(16, 10)
@export var prompt_key: StringName = &"PROMPT_USE"

var interactable: Interactable = null
var _shape: CollisionShape2D = null


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	if body_size != Vector2.ZERO:
		_shape = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = body_size
		_shape.shape = rect
		add_child(_shape)
	interactable = make_interactable(self, INTERACT_RADIUS, prompt_key)
	interactable.interacted.connect(_use)
	_restore()
	ArtStyle.watch(self)
	queue_redraw()


## An Interactable (layer 6, mask Player) with a circle of `radius`, added to `parent`.
static func make_interactable(parent: Node2D, radius: float, key: StringName) -> Interactable:
	var area: Interactable = Interactable.new()
	area.collision_layer = 32
	area.collision_mask = 2
	area.monitorable = false
	area.prompt_key = key
	area.name = "Interactable"
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	area.add_child(shape)
	parent.add_child(area)
	return area


## Gives what a chest / note / mini-boss holds: "skill:<id>" unlocks a skill (a Tàn Lửa),
## anything else is a world flag (keys, recipe scrolls, blueprints, story items).
## C4.1: a recipe scroll, a blueprint or a skill also lights the sparkle of its tavern station.
static func give_grants(grants: PackedStringArray) -> void:
	for grant: String in grants:
		if grant.begins_with("skill:"):
			GameState.unlock_skill(StringName(grant.trim_prefix("skill:")))
		else:
			GameState.world.set_flag(StringName(grant))
		var sparkle: StringName = Unlocks.new_flag_for(grant)
		if sparkle != &"":
			GameState.world.set_flag(sparkle)
		# C4.3: a Memory Fragment is relived at once in the Memory Book.
		if grant.begins_with("mem_"):
			var room: Level = SceneRouter.get_current_level()
			if room != null and room.in_ending():  # D2.1: not over a boss's last scene
				room.after_ending(func() -> void: EventBus.memory_book_requested.emit(grant))
			else:
				EventBus.memory_book_requested.emit.call_deferred(grant)


func is_done() -> bool:
	return flag_id != &"" and GameState.world.has(flag_id)


func mark_done() -> void:
	GameState.world.set_flag(flag_id)
	_restore()
	queue_redraw()


## Turns the body/interactable on or off to match the saved state (called on _ready and mark_done).
func _restore() -> void:
	pass


## True while the body blocks the way (tests, bots).
func is_solid() -> bool:
	return _shape != null and not _shape.disabled


func set_solid(solid: bool) -> void:
	if _shape != null:
		_shape.set_deferred(&"disabled", not solid)


func set_usable(usable: bool) -> void:
	interactable.enabled = usable
	if not usable:
		EventBus.interactable_unavailable.emit(interactable)


func _use(_actor: Node2D) -> void:
	pass
