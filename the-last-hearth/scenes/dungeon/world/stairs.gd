class_name MineStairs
extends WorldProp
## Stairs between two fixed floors (C2): down from the last room of a floor to the next floor's
## entrance, or up from an entrance to the stairs room above.
## C4 (MIGRATION.md §6): the stairs down from the last demo floor end the demo the first time they
## are taken with the Iron Key: the Foreman roars "KEEP DIGGING!" from below (text + sound), the
## stairs wait ROAR_TIME, then GameState.DEMO_GOAL_FLAG opens the "End of the demo" screen. An
## exported demo keeps them shut after that (toast); debug builds and the full game go down.

const ROAR_TIME: float = 2.5
const ROAR_COLOR: Color = Color(1.0, 0.35, 0.2)

## Area the stairs belong to (C5.1: the forest has its own floors).
@export var level_id: StringName = &"dungeon"
@export var target_floor: int = 2
@export var target_spawn: StringName = &"entrance"
@export var going_down: bool = true


func _init() -> void:
	body_size = Vector2.ZERO


func _ready() -> void:
	prompt_key = &"PROMPT_STAIRS_DOWN" if going_down else &"PROMPT_STAIRS_UP"
	super._ready()


## True for the stairs that end the demo (down from GameState.DEMO_LAST_FLOOR).
func ends_demo() -> bool:
	return going_down and level_id == SceneRouter.DUNGEON and target_floor == GameState.DEMO_LAST_FLOOR + 1


func _use(_actor: Node2D) -> void:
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


func _roar() -> void:
	set_usable(false)
	EventBus.sfx_requested.emit(&"boss_roar")
	WorldText.show_at(get_parent(), global_position + Vector2(0.0, -30.0), tr(&"FOREMAN_ROAR_DIG"), ROAR_COLOR, ROAR_TIME, true)
	get_tree().create_timer(ROAR_TIME, false).timeout.connect(_after_roar)


func _after_roar() -> void:
	GameState.set_flag(GameState.DEMO_GOAL_FLAG)
	set_usable(true)
