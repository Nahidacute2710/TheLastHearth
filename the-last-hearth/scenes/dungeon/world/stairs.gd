class_name MineStairs
extends WorldProp
## Stairs between two fixed floors (C2): down from the last room of a floor to the next floor's
## entrance, or up from an entrance to the stairs room above.
## C4 (MIGRATION.md §6): the stairs down from the last demo floor end the demo the first time they
## are taken with the Iron Key: the Foreman roars "KEEP DIGGING!" from below (text + sound), the
## stairs wait ROAR_TIME, then GameState.DEMO_GOAL_FLAG opens the "End of the demo" screen. An
## exported demo keeps them shut after that (toast); debug builds and the full game go down.
## D1: the first way down each floor is thick with cold; the lantern only gets through when the tavern's
## hearth is strong enough (FloorData.stairs_hearth). Little flames over the steps show how strong.

const ROAR_TIME: float = 2.5
const ROAR_COLOR: Color = Color(1.0, 0.35, 0.2)
const COLD_COLOR: Color = Color(0.45, 0.72, 0.95)
const FLAME_COLOR: Color = Color(1.0, 0.62, 0.22)
const COLD_FLOOR_Z: int = 1

## Area the stairs belong to (C5.1: the forest has its own floors).
@export var level_id: StringName = &"dungeon"
@export var target_floor: int = 2
@export var target_spawn: StringName = &"entrance"
@export var going_down: bool = true

## Set by the floor (FloorData.stairs_hearth); 0 = no cold.
var hearth_needed: int = 0:
	set(value):
		hearth_needed = value
		_refresh_cold()

var _cold: Node2D


func _init() -> void:
	body_size = Vector2.ZERO


func _ready() -> void:
	prompt_key = &"PROMPT_STAIRS_DOWN" if going_down else &"PROMPT_STAIRS_UP"
	super._ready()


## True for the stairs that end the demo (down from GameState.DEMO_LAST_FLOOR).
func ends_demo() -> bool:
	return going_down and level_id == SceneRouter.DUNGEON and target_floor == GameState.DEMO_LAST_FLOOR + 1


## The cold still holds: the hearth is too weak and nobody has ever been down there.
func is_cold() -> bool:
	if not going_down or GameState.hearth_level >= hearth_needed:
		return false
	return not GameState.world.has(StringName("lift_%d" % target_floor)) and not (ends_demo() and GameState.has_flag(GameState.DEMO_GOAL_FLAG))


func _use(_actor: Node2D) -> void:
	if is_cold():
		EventBus.toast_requested.emit(tr(&"TOAST_STAIRS_COLD") % hearth_needed)
		EventBus.sfx_requested.emit(&"skill_fail")
		return
	if ends_demo():
		if not GameState.has_flag(GameState.DEMO_GOAL_FLAG) and GameState.world.has(GameState.DEMO_KEY_FLAG):
			_roar()
			return
		if GameState.is_demo_build():
			EventBus.toast_requested.emit(tr(&"TOAST_DEMO_STAIRS"))
			return
	MineTravel.set_next(level_id, target_floor)
	SceneRouter.go_to(level_id, target_spawn)


func _draw() -> void:
	if ArtStyle.draw(self, "res://assets/environments/mine/env_mine_stairs_%s.png" % ("down" if going_down else "up"), Vector2(-16, -16)):
		return
	for i: int in 4:
		var shade: float = 0.45 - i * 0.08 if going_down else 0.2 + i * 0.08
		draw_rect(Rect2(-14, -14 + i * 7, 28, 7), Color(shade, shade * 0.9, shade * 0.8))
	draw_rect(Rect2(-14, -14, 28, 28), Color(0.6, 0.55, 0.45), false, 1.0)


func _refresh_cold() -> void:
	if is_cold() == (_cold != null):
		return
	if _cold != null:
		_cold.queue_free()
		_cold = null
		return
	_cold = Node2D.new()
	_cold.z_index = COLD_FLOOR_Z
	_cold.material = CanvasItemMaterial.new()
	(_cold.material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_cold.draw.connect(_draw_cold)
	add_child(_cold)


## Ice over the steps and one small flame per hearth level needed; the lit ones are already burning.
func _draw_cold() -> void:
	_cold.draw_rect(Rect2(-14, -14, 28, 28), Color(COLD_COLOR, 0.35))
	for i: int in 5:
		var x: float = -14.0 + i * 7.0
		_cold.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, 15), Vector2(x, 3 - (i % 2) * 6), Vector2(x + 4, 15)]), Color(COLD_COLOR.lightened(0.15 * (i % 3)), 0.75))
	for i: int in hearth_needed:
		var at: Vector2 = Vector2((i - (hearth_needed - 1) * 0.5) * 9.0, -24.0)
		var lit: bool = i < GameState.hearth_level
		_cold.draw_rect(Rect2(at + Vector2(-4, -6), Vector2(8, 10)), Color(0.05, 0.06, 0.1, 0.8))
		var color: Color = FLAME_COLOR if lit else Color(COLD_COLOR.darkened(0.45), 0.9)
		_cold.draw_colored_polygon(PackedVector2Array([at + Vector2(-3, 1), at + Vector2(0, -5), at + Vector2(3, 1), at + Vector2(0, 3)]), color)
		if lit:
			_cold.draw_rect(Rect2(at + Vector2(-1, 0), Vector2(2, 2)), Color(1.0, 0.9, 0.6))


func _roar() -> void:
	set_usable(false)
	EventBus.sfx_requested.emit(&"boss_roar")
	WorldText.over(self, tr(&"FOREMAN_ROAR_DIG"), ROAR_COLOR, ROAR_TIME, true)
	get_tree().create_timer(ROAR_TIME, false).timeout.connect(_after_roar)


func _after_roar() -> void:
	GameState.set_flag(GameState.DEMO_GOAL_FLAG)
	set_usable(true)
