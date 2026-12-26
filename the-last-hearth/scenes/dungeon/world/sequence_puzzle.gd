class_name SequencePuzzle
extends Node2D
## A "use the parts in the right order" puzzle on a fixed floor (C2, MINE_LEVEL_DESIGN.md):
## the shift lamps of 1-04 (E on each lamp), the Vael badge plates of 3-08 (step on them) and the
## forest lanterns of R1-04 (C5.1: light them in the order of Ysolde's carved notches; the lantern
## with a scratched cross instead of her mark lets the wolves out).
## D2: COUNT plates of R2-04 carry one to four notches (the child counting lamps along the road).
## D3: WINDOWS, the door lamps of four homes in V2-04 (in the order the street went dark that night),
## and BOOKS, the four chronicles of V4-04 (in the order things happened).
## D4: INN, the four lamps of the tavern in H1-07 (in the order Ysolde lit them every evening).
## Parts are built in code at `part_offsets`, each showing `part_symbols[i]`; using them in the
## order of `solution` (symbols) solves it for good: `flag_id` set, `reward_flag` (a key) given.
## A wrong part resets every part; a `trap_symbol` part also lets `trap_scene` out (×trap_count).

enum Mode { LAMPS, PLATES, LANTERNS, COUNT, WINDOWS, BOOKS, INN }

signal solved

const LAMP_COLORS: Array[Color] = [Color(1.0, 0.9, 0.5), Color(1.0, 0.7, 0.35), Color(0.6, 0.65, 1.0), Color(0.35, 0.3, 0.45), Color(0.9, 0.9, 0.9)]
const PLATE_RADIUS: float = 9.0

@export var mode: Mode = Mode.LAMPS
@export var flag_id: StringName = &""
@export var reward_flag: StringName = &""
@export var reward_warmth: int = 15
## D1: skills and story flags given with the reward, and the names toasted for them.
@export var grants: PackedStringArray = []
@export var notes: PackedStringArray = []
@export var part_offsets: PackedVector2Array = []
@export var part_symbols: PackedInt32Array = []
@export var solution: PackedInt32Array = []
@export var trap_symbol: int = -1
@export var trap_scene: PackedScene
@export var trap_count: int = 1
## Spawned on any wrong part when no trap_symbol is set (the lamps: a miner climbs out of the wall).
@export var fail_spawns_trap: bool = false
@export var symbol_keys: PackedStringArray = []

var progress: int = 0
var _lit: Array[bool] = []


func _ready() -> void:
	ArtStyle.watch(self)
	if mode == Mode.LANTERNS or mode == Mode.COUNT:
		z_index = AshFog.ABOVE_FOG_Z
	for i: int in part_offsets.size():
		_lit.append(false)
		if mode != Mode.PLATES and mode != Mode.COUNT:
			# Whose lamp, which book: the prompt itself says it.
			var named: bool = mode >= Mode.WINDOWS and part_symbols[i] < symbol_keys.size()
			var area: Interactable = WorldProp.make_interactable(self, 16.0, StringName(symbol_keys[part_symbols[i]]) if named else &"PROMPT_LIGHT_LAMP")
			area.position = part_offsets[i]
			area.interacted.connect(func(_actor: Node2D) -> void: use_part(i))
		else:
			var plate: Area2D = Area2D.new()
			plate.collision_layer = 0
			plate.collision_mask = 2
			plate.monitorable = false
			var shape: CollisionShape2D = CollisionShape2D.new()
			var circle: CircleShape2D = CircleShape2D.new()
			circle.radius = PLATE_RADIUS
			shape.shape = circle
			plate.add_child(shape)
			plate.position = part_offsets[i]
			add_child(plate)
			plate.body_entered.connect(func(body: Node2D) -> void:
				if body is Player:
					use_part(i))
	queue_redraw()


func is_solved() -> bool:
	return GameState.world.has(flag_id)


## Pure rule: the result of using a part showing `symbol` after `progress` right parts.
## 1 = solved, 0 = right so far, -1 = wrong (reset), -2 = the trap part.
static func judge(solution_symbols: PackedInt32Array, progress_now: int, symbol: int, trap: int) -> int:
	if symbol == trap:
		return -2
	if progress_now < solution_symbols.size() and solution_symbols[progress_now] == symbol:
		return 1 if progress_now + 1 == solution_symbols.size() else 0
	return -1


func use_part(index: int) -> void:
	if is_solved() or _lit[index]:
		return
	var result: int = judge(solution, progress, part_symbols[index], trap_symbol)
	if result >= 0:
		_lit[index] = true
		progress += 1
		EventBus.sfx_requested.emit(&"lever")
		if result == 1:
			_solve()
	else:
		_reset(result == -2 or fail_spawns_trap)
	queue_redraw()


func _solve() -> void:
	GameState.world.set_flag(flag_id)
	GameState.world.set_flag(reward_flag)
	WorldProp.give_grants(grants)
	if reward_warmth > 0:
		GameState.add_warmth(reward_warmth)
	EventBus.sfx_requested.emit(&"puzzle_solved")
	EventBus.toast_requested.emit(tr(&"TOAST_PUZZLE_SOLVED"))
	for note: String in notes:
		EventBus.toast_requested.emit(tr(&"TOAST_STORY_FOUND") % tr(StringName(note)))
	solved.emit()


func _reset(trap: bool) -> void:
	progress = 0
	for i: int in _lit.size():
		_lit[i] = false
	EventBus.sfx_requested.emit(&"puzzle_fail")
	if trap and trap_scene != null:
		var level: Level = SceneRouter.get_current_level()
		for i: int in trap_count:
			var enemy: Node2D = trap_scene.instantiate() as Node2D
			if level != null:
				level.add_enemy.call_deferred(enemy, global_position + Vector2(-24 + 48 * i, -36))
			else:
				get_parent().add_child(enemy)


func _draw() -> void:
	if mode == Mode.LANTERNS:
		_draw_lanterns()
		return
	if mode >= Mode.WINDOWS:
		for i: int in part_offsets.size():
			var lit_now: bool = is_solved() or _lit[i]
			if mode == Mode.INN:
				_draw_inn_lamp(part_offsets[i], part_symbols[i], lit_now)
			elif mode == Mode.WINDOWS:
				_draw_door_lamp(part_offsets[i], part_symbols[i], lit_now)
			else:
				_draw_chronicle(part_offsets[i], part_symbols[i], lit_now)
		return
	for i: int in part_offsets.size():
		var at: Vector2 = part_offsets[i]
		var symbol: int = part_symbols[i] if i < part_symbols.size() else 0
		var on: bool = is_solved() or _lit[i]
		if mode == Mode.LAMPS:
			var lamp: String = "res://assets/environments/mine/env_puzzle_lamp_%s.png" % ("on_%d" % (symbol % 4) if on else "off")
			if ArtStyle.draw(self, lamp, at + Vector2(-8, -33)):
				_draw_symbol(at + Vector2(0, 4), symbol)
				continue
			draw_rect(Rect2(at + Vector2(-3, -14), Vector2(6, 12)), Color(0.3, 0.25, 0.2))
			draw_circle(at + Vector2(0, -16), 5.0, LAMP_COLORS[symbol % LAMP_COLORS.size()] if on else Color(0.2, 0.18, 0.16))
			_draw_symbol(at + Vector2(0, 4), symbol)
		else:
			if not ArtStyle.draw(self, "res://assets/environments/world/env_floor_plate_%s.png" % ("on" if on else "off"), at + Vector2(-12, -12)):
				draw_circle(at, PLATE_RADIUS, Color(0.5, 0.45, 0.35) if on else Color(0.3, 0.28, 0.25))
			if mode == Mode.COUNT:
				_draw_notches(at, symbol, on)
			else:
				_draw_symbol(at, symbol)


## 1–4 strokes, and that many tiny lamps lit once it was stepped on.
func _draw_notches(at: Vector2, count: int, on: bool) -> void:
	for n: int in count:
		var x: float = (n - (count - 1) * 0.5) * 4.0
		draw_line(at + Vector2(x, -4), at + Vector2(x, 3), Color(1.0, 0.85, 0.45) if on else Color(0.95, 0.9, 0.78), 1.5)
		if on:
			draw_circle(at + Vector2(x, -7), 1.5, Color(1.0, 0.75, 0.35))


## Shift / badge symbols drawn with simple shapes (placeholders, ART_BIBLE §10).
func _draw_symbol(at: Vector2, symbol: int) -> void:
	var ink: Color = Color(0.9, 0.85, 0.7)
	if mode == Mode.LAMPS:
		match symbol:
			0:
				draw_circle(at, 3.0, ink)
			1:
				draw_arc(at, 3.0, PI * 0.5, PI * 1.5, 8, ink, 2.0)
			2:
				draw_arc(at, 3.0, -PI * 0.3, PI * 1.3, 8, ink, 1.0)
			_:
				draw_circle(at, 3.0, Color(0.1, 0.1, 0.1))
		return
	match symbol:
		0:  # flame
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(3, 3), at + Vector2(-3, 3)]), Color(1.0, 0.6, 0.2))
		1:  # hammer
			draw_rect(Rect2(at + Vector2(-4, -4), Vector2(8, 3)), ink)
			draw_line(at + Vector2(0, -1), at + Vector2(0, 5), ink, 2.0)
		2:  # crown
			draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 3), at + Vector2(-5, -3), at + Vector2(-2, 0), at + Vector2(0, -4), at + Vector2(2, 0), at + Vector2(5, -3), at + Vector2(5, 3)]), Color(0.95, 0.8, 0.3))
		3:  # eye
			draw_arc(at, 4.0, 0.0, TAU, 10, ink, 1.0)
			draw_circle(at, 1.5, ink)
		_:  # key
			draw_circle(at + Vector2(-2, 0), 2.0, ink)
			draw_line(at, at + Vector2(5, 0), ink, 2.0)


## C5.1 forest lanterns: a post and lamp per part, Ysolde's star and 1–4 notches carved below it
## (the decoy has a scratched cross); the stone in the middle shows her star and the 1 → 4 order.
func _draw_lanterns() -> void:
	var ink: Color = Color(0.95, 0.85, 0.6)
	draw_rect(Rect2(-10, -6, 20, 12), Color(0.32, 0.3, 0.3))
	_draw_star(Vector2(-6, 0), 3.0, ink)
	for n: int in 4:
		draw_line(Vector2(-1 + n * 3, -3), Vector2(-1 + n * 3, -3 + (n + 1) * 1.5), ink, 1.0)
	for i: int in part_offsets.size():
		var at: Vector2 = part_offsets[i]
		var symbol: int = part_symbols[i] if i < part_symbols.size() else 0
		var on: bool = is_solved() or _lit[i]
		if not ArtStyle.draw(self, "res://assets/environments/forest/env_forest_post_%s.png" % ("lit" if on else "unlit"), at + Vector2(-12, -36)):
			_draw_plain_lantern(at, on)
		var mark: Vector2 = at + Vector2(0, 6)
		if symbol == trap_symbol:
			draw_line(mark + Vector2(-3, -3), mark + Vector2(3, 3), Color(0.6, 0.6, 0.6), 1.0)
			draw_line(mark + Vector2(3, -3), mark + Vector2(-3, 3), Color(0.6, 0.6, 0.6), 1.0)
			continue
		_draw_star(mark + Vector2(-5, 0), 2.5, ink)
		for n: int in symbol:
			draw_line(mark + Vector2(n * 3, -3), mark + Vector2(n * 3, 3), ink, 1.0)


## A lamp on its post and the sign that hangs from it: a boot, two dots (twins), a cat, nothing.
func _draw_door_lamp(at: Vector2, symbol: int, on: bool) -> void:
	if not ArtStyle.draw(self, "res://assets/environments/ruins/env_ruins_street_lamp_%s.png" % ("lit" if on else "dark"), at + Vector2(-14, -62)):
		_draw_plain_lantern(at, on)
	if on:
		draw_circle(at + Vector2(0, -50), 16.0, Color(1.0, 0.7, 0.3, 0.16))
	var sign_at: Vector2 = at + Vector2(12, -30)
	draw_line(sign_at + Vector2(-11, -8), sign_at + Vector2(6, -8), Color("262a36"), 2.0)
	draw_rect(Rect2(sign_at + Vector2(-7, -7), Vector2(14, 13)), Color("1c1622"))
	draw_rect(Rect2(sign_at + Vector2(-6, -6), Vector2(12, 11)), Color("8a5a3c"))
	var ink: Color = Color("f3ead2")
	match symbol:
		0:
			draw_rect(Rect2(sign_at + Vector2(-2, -5), Vector2(3, 6)), ink)
			draw_rect(Rect2(sign_at + Vector2(-2, 1), Vector2(6, 2)), ink)
		1:
			draw_circle(sign_at + Vector2(-2.5, -1), 2.0, ink)
			draw_circle(sign_at + Vector2(2.5, -1), 2.0, ink)
		2:
			draw_circle(sign_at, 3.0, ink)
			draw_colored_polygon(PackedVector2Array([sign_at + Vector2(-3, -1), sign_at + Vector2(-3, -5), sign_at + Vector2(0, -2)]), ink)
			draw_colored_polygon(PackedVector2Array([sign_at + Vector2(3, -1), sign_at + Vector2(3, -5), sign_at + Vector2(0, -2)]), ink)


## A lamp of the inn on its hook, and under it the place it hangs at upstairs: the door, the counter
## (a mug), the stove (a flame), the stairs.
func _draw_inn_lamp(at: Vector2, symbol: int, on: bool) -> void:
	draw_circle(at + Vector2(0, 2), 9.0, Color(0, 0, 0, 0.35))
	draw_rect(Rect2(at + Vector2(-2, -44), Vector2(4, 46)), Color("20141a"))
	draw_rect(Rect2(at + Vector2(-1, -43), Vector2(2, 44)), Color("5a3626"))
	draw_line(at + Vector2(0, -43), at + Vector2(9, -43), Color("262a36"), 2.0)
	var lamp: Vector2 = at + Vector2(9, -34)
	draw_rect(Rect2(lamp + Vector2(-5, -7), Vector2(10, 14)), Color("20141a"))
	draw_rect(Rect2(lamp + Vector2(-4, -6), Vector2(8, 2)), Color("8a5a3c"))
	draw_rect(Rect2(lamp + Vector2(-4, 4), Vector2(8, 2)), Color("8a5a3c"))
	draw_rect(Rect2(lamp + Vector2(-3, -4), Vector2(6, 8)), Color(1.0, 0.75, 0.35) if on else Color("3a3440"))
	if on:
		draw_circle(lamp, 3.0, Color(1.0, 0.95, 0.75))
		draw_circle(lamp, 17.0, Color(1.0, 0.7, 0.3, 0.17))
	var sign_at: Vector2 = at + Vector2(0, -16)
	draw_rect(Rect2(sign_at + Vector2(-8, -8), Vector2(16, 15)), Color("1c1622"))
	draw_rect(Rect2(sign_at + Vector2(-7, -7), Vector2(14, 13)), Color("8a5a3c"))
	var ink: Color = Color("f3ead2")
	match symbol:
		0:
			draw_rect(Rect2(sign_at + Vector2(-3, -5), Vector2(6, 9)), ink)
			draw_rect(Rect2(sign_at + Vector2(1, -1), Vector2(1, 2)), Color("8a5a3c"))
		1:
			draw_rect(Rect2(sign_at + Vector2(-4, -4), Vector2(6, 8)), ink)
			draw_rect(Rect2(sign_at + Vector2(2, -2), Vector2(3, 4)), ink, false, 1.0)
		2:
			draw_colored_polygon(PackedVector2Array([sign_at + Vector2(0, -6), sign_at + Vector2(4, 1), sign_at + Vector2(2, 4), sign_at + Vector2(-2, 4), sign_at + Vector2(-4, 1)]), ink)
		_:
			for i: int in 4:
				draw_rect(Rect2(sign_at + Vector2(-5 + i * 2.5, 2 - i * 2), Vector2(3, 2 + i * 2)), ink)


## A chronicle on its stand, shut or open; ribbons on its back are not its number.
func _draw_chronicle(at: Vector2, symbol: int, open_now: bool) -> void:
	var cover: Color = [Color("7a2f36"), Color("3d5a80"), Color("4f6b3a"), Color("2a2433")][symbol % 4]
	draw_circle(at + Vector2(0, 2), 11.0, Color(0, 0, 0, 0.35))
	draw_rect(Rect2(at + Vector2(-4, -14), Vector2(8, 17)), Color("20141a"))
	draw_rect(Rect2(at + Vector2(-3, -13), Vector2(6, 15)), Color("5a3626"))
	draw_rect(Rect2(at + Vector2(-9, 0), Vector2(18, 4)), Color("5a3626"))
	if open_now:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-14, -22), at + Vector2(14, -22), at + Vector2(12, -12), at + Vector2(-12, -12)]), Color("20141a"))
		draw_colored_polygon(PackedVector2Array([at + Vector2(-13, -21), at + Vector2(13, -21), at + Vector2(11, -13), at + Vector2(-11, -13)]), Color("f3ead2"))
		draw_line(at + Vector2(0, -21), at + Vector2(0, -13), Color("9a8f7e"), 1.0)
		for row: int in 3:
			draw_line(at + Vector2(-9, -19 + row * 2), at + Vector2(-3, -19 + row * 2), Color("8fe8ff"), 1.0)
			draw_line(at + Vector2(3, -19 + row * 2), at + Vector2(9, -19 + row * 2), Color("8fe8ff"), 1.0)
		return
	draw_rect(Rect2(at + Vector2(-10, -23), Vector2(20, 11)), Color("20141a"))
	draw_rect(Rect2(at + Vector2(-9, -22), Vector2(18, 9)), cover)
	draw_rect(Rect2(at + Vector2(-9, -14), Vector2(18, 1)), Color("f3ead2"))
	draw_rect(Rect2(at + Vector2(-3, -19), Vector2(6, 3)), Color("d8a24a"))


func _draw_plain_lantern(at: Vector2, on: bool) -> void:
	draw_rect(Rect2(at + Vector2(-2, -18), Vector2(4, 18)), Color(0.28, 0.22, 0.16))
	draw_rect(Rect2(at + Vector2(-5, -26), Vector2(10, 9)), Color(0.2, 0.18, 0.16))
	draw_circle(at + Vector2(0, -21.5), 3.5, Color(1.0, 0.75, 0.35) if on else Color(0.25, 0.2, 0.17))
	if on:
		draw_circle(at + Vector2(0, -21.5), 10.0, Color(1.0, 0.7, 0.3, 0.18))


func _draw_star(at: Vector2, radius: float, color: Color) -> void:
	for k: int in 4:
		var angle: float = k * PI * 0.25
		draw_line(at - Vector2.from_angle(angle) * radius, at + Vector2.from_angle(angle) * radius, color, 1.0)
