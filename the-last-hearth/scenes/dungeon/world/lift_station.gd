class_name LiftStation
extends WorldProp
## Lift of a fixed floor (C2, MINE_LEVEL_DESIGN.md §5). On floor 1 the cage beside the ladder
## takes Maren down to the deepest station working (none yet: a toast). On deeper floors the first
## use pulls the lever (`flag_id` = "lift_<floor>", kept for good); after that it takes her up to
## the tavern. 🧪 one rule instead of a floor menu (DECISION_LOG C2.3).

@export var floor_number: int = 1


func _init() -> void:
	body_size = Vector2(24, 12)
	prompt_key = &"PROMPT_LIFT"


## Deepest floor with a working station (0 = none).
static func deepest_station() -> int:
	var deepest: int = 0
	for floor_index: int in range(2, MineTravel.FLOOR_COUNT + 1):
		if GameState.world.has(station_flag(floor_index)):
			deepest = floor_index
	return deepest


static func station_flag(floor_index: int) -> StringName:
	return StringName("lift_%d" % floor_index)


func _use(_actor: Node2D) -> void:
	if floor_number == 1:
		var target: int = deepest_station()
		if target == 0:
			EventBus.toast_requested.emit(tr(&"TOAST_LIFT_NO_STATION"))
			return
		EventBus.sfx_requested.emit(&"gate_open")
		MineTravel.next_floor = target
		SceneRouter.go_to(SceneRouter.DUNGEON, &"lift")
		return
	if not is_done():
		EventBus.toast_requested.emit(tr(&"TOAST_LIFT_STATION_ON"))
		EventBus.sfx_requested.emit(&"lever")
		mark_done()
		return
	SceneRouter.go_to(SceneRouter.TAVERN, &"cellar_door")


func _draw() -> void:
	var on: bool = floor_number == 1 or is_done()
	if ArtStyle.draw(self, "res://assets/environments/mine/env_lift_%s.png" % ("on" if on else "off"), Vector2(-16, -44)):
		return
	draw_rect(Rect2(-12, -26, 24, 26), Color(0.25, 0.24, 0.26))
	draw_rect(Rect2(-12, -26, 24, 26), Color(0.6, 0.55, 0.45), false, 1.0)
	for i: int in 3:
		draw_line(Vector2(-8 + i * 8, -26), Vector2(-8 + i * 8, 0), Color(0.45, 0.42, 0.4), 1.0)
	draw_circle(Vector2(0, -30), 3.0, Color(1.0, 0.75, 0.3) if on else Color(0.3, 0.25, 0.2))
