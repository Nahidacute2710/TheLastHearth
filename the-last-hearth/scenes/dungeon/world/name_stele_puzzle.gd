class_name NameStelePuzzle
extends Node2D
## Sổ Tên (C6, RUINS_DESIGN.md §3.1): the ash rubbed out the first letter of every keeper's name.
## Pick up a letter stone (E), put it before the name it belongs to (E). The right letters are told
## elsewhere on the floor (portraits, roll call, school slate): remembering, not guessing. Five names
## solve it (`flag_id`, `reward_flag` with a toast); the sixth starts with a letter no stone has and
## only lights when Maren carries the badge of T2-S. A wrong stone just drops back. Lit names are
## saved as bits in `<flag_id>_rows`.

signal solved

const NAMES: PackedStringArray = ["Torin", "Maela", "Bess", "Caspar", "Hale", "Y"]
const LAST_ROW: int = 5
const STONES: PackedStringArray = ["B", "H", "T", "D", "C", "M"]
const ROW_STEP: float = 44.0
const ROW_Y: float = -20.0
const STONE_Y: float = 56.0
const BADGE_FLAG: StringName = &"relic_ruins_badge"
const FONT_SIZE: int = 10
const WARM: Color = Color(1.0, 0.78, 0.4)
const COLD: Color = Color(0.72, 0.76, 0.84)

@export var flag_id: StringName = &""
@export var reward_flag: StringName = &""
@export var reward_warmth: int = 15

## Index of the stone in Maren's hand, -1 = none.
var carried: int = -1
var _used: Array[bool] = [false, false, false, false, false, false]


func _ready() -> void:
	Vfx.make_emissive(self)
	for row: int in NAMES.size():
		var area: Interactable = WorldProp.make_interactable(self, 17.0, &"PROMPT_PLACE_LETTER")
		area.position = row_spot(row) + Vector2(0, 10)
		area.interacted.connect(func(_actor: Node2D) -> void: use_row(row))
		if is_row_lit(row) and row != LAST_ROW:
			_used[STONES.find(NAMES[row][0])] = true
	for stone: int in STONES.size():
		var area: Interactable = WorldProp.make_interactable(self, 14.0, &"PROMPT_TAKE_LETTER")
		area.position = stone_spot(stone)
		area.name = "Stone%d" % stone
		area.enabled = not _used[stone]
		area.interacted.connect(func(_actor: Node2D) -> void: take(stone))
	var wall: StaticBody2D = StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(ROW_STEP * NAMES.size(), 14)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(0, ROW_Y - 8)
	add_child(wall)
	ArtStyle.watch(self)


static func row_spot(row: int) -> Vector2:
	return Vector2((row - 2.5) * ROW_STEP, ROW_Y)


static func stone_spot(stone: int) -> Vector2:
	return Vector2((stone - 2.5) * 38.0, STONE_Y + (8.0 if stone % 2 == 0 else -6.0))


func is_solved() -> bool:
	return GameState.world.has(flag_id)


func is_row_lit(row: int) -> bool:
	return (GameState.world.get_value(_rows_flag()) >> row) & 1 == 1


func lit_count() -> int:
	var count: int = 0
	for row: int in LAST_ROW:
		count += 1 if is_row_lit(row) else 0
	return count


## Pure rule: does `letter` start the name of `row`? (Never for the last one: no stone fits.)
static func fits(row: int, letter: String) -> bool:
	return row != LAST_ROW and NAMES[row].begins_with(letter)


func take(stone: int) -> void:
	if _used[stone]:
		return
	carried = stone
	EventBus.sfx_requested.emit(&"pickup")
	queue_redraw()


func use_row(row: int) -> void:
	if is_row_lit(row):
		return
	if row == LAST_ROW:
		if GameState.world.has(BADGE_FLAG):
			_light_row(row)
			EventBus.toast_requested.emit(tr(&"TOAST_LAST_NAME_LIT"))
		else:
			EventBus.toast_requested.emit(tr(&"TOAST_LAST_NAME"))
		return
	if carried < 0:
		EventBus.toast_requested.emit(tr(&"TOAST_NEED_LETTER"))
		return
	var stone: int = carried
	carried = -1
	if not fits(row, STONES[stone]):
		EventBus.sfx_requested.emit(&"puzzle_fail")
		queue_redraw()
		return
	_used[stone] = true
	(get_node("Stone%d" % stone) as Interactable).enabled = false
	_light_row(row)
	if lit_count() == LAST_ROW and not is_solved():
		_solve()


func _light_row(row: int) -> void:
	GameState.world.set_flag(_rows_flag(), GameState.world.get_value(_rows_flag()) | (1 << row))
	EventBus.sfx_requested.emit(&"name_whisper")
	if Vfx.enabled():
		MemoryMote.spawn(self, global_position + row_spot(row), 0.1)
	queue_redraw()


func _solve() -> void:
	GameState.world.set_flag(flag_id)
	WorldProp.give_grants([String(reward_flag)])
	if reward_warmth > 0:
		GameState.add_warmth(reward_warmth)
	EventBus.sfx_requested.emit(&"puzzle_solved")
	EventBus.toast_requested.emit(tr(&"TOAST_STORY_FOUND") % tr(StringName(String(reward_flag).to_upper())))
	solved.emit()


func _rows_flag() -> StringName:
	return StringName(String(flag_id) + "_rows")


func _process(_delta: float) -> void:
	if carried >= 0:
		queue_redraw()


func _draw() -> void:
	var font: Font = WorldText.THEME.default_font
	if not ArtStyle.draw(self, "res://assets/environments/ruins/env_ruins_stele.png", Vector2(-136, ROW_Y - 48)):
		draw_rect(Rect2(-ROW_STEP * 3.0, ROW_Y - 40, ROW_STEP * 6.0, 42), Color(0.42, 0.44, 0.5))
	for row: int in NAMES.size():
		var lit: bool = is_row_lit(row)
		var rest: String = NAMES[row].substr(1) if row != LAST_ROW else "—"
		var line: String = (NAMES[row][0] if lit else "_") + rest
		var at: Vector2 = row_spot(row) + Vector2(-ROW_STEP * 0.5, -12)
		draw_string(font, at, line, HORIZONTAL_ALIGNMENT_CENTER, ROW_STEP, FONT_SIZE, WARM if lit else COLD)
	for stone: int in STONES.size():
		if not _used[stone] and stone != carried:
			_draw_stone(font, stone_spot(stone), STONES[stone])
	var maren: Player = _player() if carried >= 0 else null
	if maren != null:
		_draw_stone(font, to_local(maren.global_position) + Vector2(0, -36), STONES[carried])


func _draw_stone(font: Font, at: Vector2, letter: String) -> void:
	draw_rect(Rect2(at + Vector2(-7, -7), Vector2(14, 13)), Color(0.24, 0.26, 0.32))
	draw_rect(Rect2(at + Vector2(-6, -6), Vector2(12, 10)), Color(0.7, 0.72, 0.76))
	draw_string(font, at + Vector2(-7, 3), letter, HORIZONTAL_ALIGNMENT_CENTER, 14, FONT_SIZE, Color(0.16, 0.16, 0.2))


func _player() -> Player:
	var level: Level = SceneRouter.get_current_level()
	return level.get_player() as Player if level != null else null
