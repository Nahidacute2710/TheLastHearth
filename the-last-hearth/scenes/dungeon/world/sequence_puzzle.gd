class_name SequencePuzzle
extends Node2D
## A "use the parts in the right order" puzzle on a fixed floor (C2, MINE_LEVEL_DESIGN.md):
## the shift lamps of 1-04 (E on each lamp), the Vael badge plates of 3-08 (step on them) and the
## forest lanterns of R1-04 (C5.1: light them in the order of Ysolde's carved notches; the lantern
## with a scratched cross instead of her mark lets the wolves out).
## D2: COUNT plates of R2-04 carry one to four notches (the child counting lamps along the road).
## Parts are built in code at `part_offsets`, each showing `part_symbols[i]`; using them in the
## order of `solution` (symbols) solves it for good: `flag_id` set, `reward_flag` (a key) given.
## A wrong part resets every part; a `trap_symbol` part also lets `trap_scene` out (×trap_count).

enum Mode { LAMPS, PLATES, LANTERNS, COUNT }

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
			var area: Interactable = WorldProp.make_interactable(self, 14.0, &"PROMPT_LIGHT_LAMP")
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
