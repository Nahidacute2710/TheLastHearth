class_name StatuePuzzle
extends Node2D
## Tượng Hướng Lửa (C6, RUINS_DESIGN.md §2.1): four torch-bearers on turning bases around a cold
## furnace. "A fire keeper never turns their back on the fire": all four facing in light the furnace
## and give `reward_flag`. Second layer: Fire Eye shows "except the one who forgot their name" on the
## statue whose finger is bent; turning only that one outward gives `second_flag`.
## Facings: 0 east, 1 south, 2 west, 3 north; saved as base 4 in `<flag_id>_state`. No penalty.

signal solved

const SPOTS: Array[Vector2] = [Vector2(-72, 4), Vector2(0, -44), Vector2(72, 4), Vector2(0, 52)]
## The facing that looks at the furnace, per statue.
const INWARD: Array[int] = [0, 1, 2, 3]
const START: Array[int] = [2, 0, 2, 1]
## The statue that forgot its name (bent finger).
const ODD: int = 2
const ART: String = "res://assets/environments/ruins/env_ruins_statue_%s.png"
const FACING_NAMES: PackedStringArray = ["side", "front", "side", "back"]
const REVEAL_GROUP: StringName = &"fire_eye_reveal"

@export var flag_id: StringName = &""
@export var reward_flag: StringName = &""
@export var second_flag: StringName = &""
@export var reward_warmth: int = 15

var facings: Array[int] = []
var _revealed: bool = false


func _ready() -> void:
	add_to_group(REVEAL_GROUP)
	facings = _load_facings()
	for i: int in SPOTS.size():
		_add_body(SPOTS[i], Vector2(16, 10))
		var area: Interactable = WorldProp.make_interactable(self, 18.0, &"PROMPT_TURN_STATUE")
		area.position = SPOTS[i]
		area.interacted.connect(func(_actor: Node2D) -> void: turn(i))
	_add_body(Vector2.ZERO, Vector2(26, 14))
	var furnace: Interactable = WorldProp.make_interactable(self, 24.0, &"PROMPT_READ")
	furnace.interacted.connect(func(_actor: Node2D) -> void: WallReading.show_text(&"RUINS_READ_FURNACE"))
	LightPool.attach(self, Vector2(0, -8), 60.0, Vfx.FIRE_ORANGE, 0.7, is_solved)
	ArtStyle.watch(self)
	queue_redraw()


func is_solved() -> bool:
	return GameState.world.has(flag_id)


func set_revealed(value: bool) -> void:
	_revealed = value
	queue_redraw()


## Pure rule: 1 = all look at the fire, 2 = all but the odd one, which looks away, 0 = neither.
static func judge(state: Array[int]) -> int:
	var inward: int = 0
	for i: int in state.size():
		if state[i] == INWARD[i]:
			inward += 1
	if inward == state.size():
		return 1
	if inward == state.size() - 1 and state[ODD] == (INWARD[ODD] + 2) % 4:
		return 2
	return 0


func turn(index: int) -> void:
	facings[index] = (facings[index] + 1) % 4
	EventBus.sfx_requested.emit(&"statue_scrape")
	GameState.world.set_flag(_state_flag(), _pack(facings) + 1)
	match judge(facings):
		1:
			_reward(flag_id, reward_flag)
		2:
			_reward(StringName(String(flag_id) + "_second"), second_flag)
	queue_redraw()


func _reward(done_flag: StringName, reward: StringName) -> void:
	if GameState.world.has(done_flag):
		return
	GameState.world.set_flag(done_flag)
	GameState.world.set_flag(reward)
	if reward_warmth > 0:
		GameState.add_warmth(reward_warmth)
	EventBus.sfx_requested.emit(&"puzzle_solved")
	if done_flag == flag_id:
		EventBus.toast_requested.emit(tr(&"TOAST_PUZZLE_SOLVED"))
		EventBus.fire_lit.emit(global_position)
	else:
		EventBus.toast_requested.emit(tr(&"TOAST_CHEST_FOUND") % tr(&"ITEM_KEY_HEARTHKEEPERS"))
	solved.emit()


func _state_flag() -> StringName:
	return StringName(String(flag_id) + "_state")


static func _pack(state: Array[int]) -> int:
	var value: int = 0
	for i: int in state.size():
		value += state[i] << (2 * i)
	return value


func _load_facings() -> Array[int]:
	var value: int = GameState.world.get_value(_state_flag())
	if value == 0:
		return START.duplicate()
	var state: Array[int] = []
	for i: int in SPOTS.size():
		state.append(((value - 1) >> (2 * i)) & 3)
	return state


func _add_body(at: Vector2, size: Vector2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	body.position = at
	add_child(body)


func _draw() -> void:
	if not ArtStyle.draw(self, "res://assets/environments/ruins/env_ruins_furnace_%s.png" % ("lit" if is_solved() else "dark"), Vector2(-24, -30)):
		draw_rect(Rect2(-13, -12, 26, 18), Color(0.5, 0.5, 0.55))
		draw_circle(Vector2(0, -8), 6.0, Color(1.0, 0.6, 0.2) if is_solved() else Color(0.15, 0.15, 0.18))
	for i: int in SPOTS.size():
		var at: Vector2 = SPOTS[i]
		var facing: int = facings[i]
		var tex: Texture2D = ArtStyle.texture(ART % FACING_NAMES[facing])
		if tex != null:
			draw_set_transform(at, 0.0, Vector2(-1.0 if facing == 2 else 1.0, 1.0))
			draw_texture(tex, Vector2(-16, -42))
			ArtStyle.record(self, tex, Rect2(Vector2(-16, -42), tex.get_size()))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_rect(Rect2(at + Vector2(-6, -24), Vector2(12, 26)), Color(0.7, 0.7, 0.74))
		# Where the torch points: always drawn, so the facing reads at a glance.
		var tip: Vector2 = Vector2.from_angle(facing * PI * 0.5)
		var foot: Vector2 = at + Vector2(0, 8) + tip * 12.0
		var side: Vector2 = tip.orthogonal() * 3.0
		draw_colored_polygon(PackedVector2Array([foot + tip * 5.0, foot + side, foot - side]), Color(1.0, 0.72, 0.3) if facing == INWARD[i] else Color(0.62, 0.68, 0.76))
		if i == ODD:
			draw_line(at + Vector2(7, -16), at + Vector2(11, -13), Color(0.8, 0.82, 0.88), 2.0)
	if _revealed:
		var font: Font = WorldText.THEME.default_font
		draw_string_outline(font, SPOTS[ODD] + Vector2(-90, -48), tr(&"RUINS_READ_ODD_STATUE"), HORIZONTAL_ALIGNMENT_CENTER, 180, 10, 3, Color(0.08, 0.07, 0.1))
		draw_string(font, SPOTS[ODD] + Vector2(-90, -48), tr(&"RUINS_READ_ODD_STATUE"), HORIZONTAL_ALIGNMENT_CENTER, 180, 10, Color(1.0, 0.85, 0.35))
