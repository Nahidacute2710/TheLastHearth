class_name MoonlightPuzzle
extends Node2D
## Moonlight through the canopy of R3-04 (C5.1, MINE_LEVEL_DESIGN.md §7): five branch clumps hide
## the moon; cutting one (E at its trunk) lets a slanted beam through. The moon hangs to the left,
## so a beam lands BEAM_SLANT to the right of its branch. Light all three rune stones to solve it.
## A beam on bare ground wakes the Ash Wisp nesting in that branch and every branch grows back.

signal solved

const BRANCH_XS: Array[float] = [-96.0, -32.0, 0.0, 32.0, 96.0]
const BRANCH_Y: float = -56.0
const GROUND_Y: float = 48.0
const BEAM_SLANT: float = 32.0
const STONES: Array[Vector2] = [Vector2(-64, 48), Vector2(0, 48), Vector2(64, 48)]
const STONE_RADIUS: float = 10.0
const MOON: Vector2 = Vector2(-150, -96)
const WISP_SCENE: PackedScene = preload("res://scenes/enemies/ash_wisp.tscn")

@export var flag_id: StringName = &""
@export var reward_flag: StringName = &""
@export var reward_warmth: int = 15

var cut: Array[bool] = [false, false, false, false, false]


func _ready() -> void:
	z_index = AshFog.ABOVE_FOG_Z
	for i: int in BRANCH_XS.size():
		var area: Interactable = WorldProp.make_interactable(self, 14.0, &"PROMPT_CUT_BRANCH")
		area.position = Vector2(BRANCH_XS[i], BRANCH_Y + 24.0)
		area.interacted.connect(func(_actor: Node2D) -> void: cut_branch(i))


func is_solved() -> bool:
	return GameState.world.has(flag_id)


## Pure rule: where the beam of branch `i` lands.
static func beam_spot(i: int) -> Vector2:
	return Vector2(BRANCH_XS[i] + BEAM_SLANT, GROUND_Y)


## Pure rule: the stone a branch's beam lights (-1 = bare ground).
static func stone_of(i: int) -> int:
	for s: int in STONES.size():
		if beam_spot(i).distance_to(STONES[s]) <= STONE_RADIUS:
			return s
	return -1


func lit_stones() -> int:
	var count: int = 0
	for i: int in cut.size():
		if cut[i] and stone_of(i) >= 0:
			count += 1
	return count


func cut_branch(i: int) -> void:
	if is_solved() or cut[i]:
		return
	EventBus.sfx_requested.emit(&"wood_chop")
	if stone_of(i) < 0:
		_wake_wisp(i)
		for k: int in cut.size():
			cut[k] = false
		EventBus.sfx_requested.emit(&"puzzle_fail")
		queue_redraw()
		return
	cut[i] = true
	if lit_stones() == STONES.size():
		_solve()
	queue_redraw()


func _wake_wisp(i: int) -> void:
	var wisp: Node2D = WISP_SCENE.instantiate() as Node2D
	var at: Vector2 = global_position + Vector2(BRANCH_XS[i], BRANCH_Y + 16.0)
	var level: Level = SceneRouter.get_current_level()
	if level != null and level.is_ancestor_of(self):
		level.add_enemy.call_deferred(wisp, at)
	else:
		get_parent().add_child(wisp)
		wisp.global_position = at


func _solve() -> void:
	GameState.world.set_flag(flag_id)
	GameState.world.set_flag(reward_flag)
	if reward_warmth > 0:
		GameState.add_warmth(reward_warmth)
	EventBus.sfx_requested.emit(&"puzzle_solved")
	EventBus.toast_requested.emit(tr(&"TOAST_PUZZLE_SOLVED"))
	solved.emit()


func _draw() -> void:
	var done: bool = is_solved()
	# The moon to the upper left, with a short ray showing the slant of the light.
	draw_circle(MOON, 8.0, Color(0.85, 0.9, 1.0))
	draw_circle(MOON + Vector2(3, -2), 7.0, Color(0.1, 0.1, 0.14))
	draw_line(MOON + Vector2(10, 10), MOON + Vector2(10, 10) + Vector2(BEAM_SLANT, GROUND_Y - BRANCH_Y).normalized() * 18.0, Color(0.8, 0.85, 1.0, 0.6), 1.0)
	for i: int in BRANCH_XS.size():
		var open_now: bool = cut[i] or (done and stone_of(i) >= 0)
		var top: Vector2 = Vector2(BRANCH_XS[i], BRANCH_Y)
		if open_now:
			var land: Vector2 = beam_spot(i)
			draw_colored_polygon(PackedVector2Array([top + Vector2(-5, 0), top + Vector2(5, 0), land + Vector2(7, 0), land + Vector2(-7, 0)]), Color(0.8, 0.87, 1.0, 0.25))
			draw_circle(land, 8.0, Color(0.8, 0.87, 1.0, 0.35))
			if not ArtStyle.draw(self, "res://assets/environments/forest/env_moon_branch_cut.png", top + Vector2(-24, -20)):
				draw_line(top + Vector2(0, 6), top + Vector2(0, 24), Color(0.3, 0.22, 0.15), 2.0)
		elif not ArtStyle.draw(self, "res://assets/environments/forest/env_moon_branch.png", top + Vector2(-24, -20)):
			draw_line(top + Vector2(0, 6), top + Vector2(0, 24), Color(0.3, 0.22, 0.15), 2.0)
			draw_circle(top, 13.0, Color(0.12, 0.16, 0.1))
			draw_circle(top + Vector2(-5, 3), 8.0, Color(0.16, 0.2, 0.12))
	for s: int in STONES.size():
		var on: bool = done
		for i: int in cut.size():
			on = on or (cut[i] and stone_of(i) == s)
		if ArtStyle.draw(self, "res://assets/environments/forest/env_moon_stone_%s.png" % ("lit" if on else "dark"), STONES[s] + Vector2(-12, -12)):
			continue
		draw_circle(STONES[s], STONE_RADIUS - 3.0, Color(0.55, 0.6, 0.7) if on else Color(0.3, 0.3, 0.32))
		draw_arc(STONES[s], STONE_RADIUS - 6.0, 0.0, TAU, 8, Color(0.85, 0.95, 1.0) if on else Color(0.45, 0.45, 0.5), 1.0)
