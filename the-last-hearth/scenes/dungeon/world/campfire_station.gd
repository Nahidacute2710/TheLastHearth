class_name CampfireStation
extends WorldProp
## Campfire of a forest floor (C5.1, MINE_LEVEL_DESIGN.md §7): the forest's lift. On floor 1 the
## fire by the road home takes Maren to the deepest campfire she lit (none yet: a toast). On deeper
## floors the first use lights it (`flag_id` = "camp_<floor>", kept for good); after that it takes
## her home to the tavern.

## C6.5: the campfire behind the Guild Seal door on the last floor, nearer the boss.
const SEAL_CAMP: StringName = &"camp_seal"
const SEAL_ROOM: StringName = &"R4-V"

@export var floor_number: int = 1
@export var room_id: StringName = &""


func _init() -> void:
	body_size = Vector2(20, 10)
	prompt_key = &"PROMPT_CAMPFIRE"


func _ready() -> void:
	super._ready()
	z_index = AshFog.ABOVE_FOG_Z
	Vfx.make_emissive(self)
	LightPool.attach(self, Vector2(0, -6), 56.0, Vfx.FIRE_ORANGE, 0.65)


## Deepest forest floor with a lit campfire (0 = none).
static func deepest_camp() -> int:
	var deepest: int = 0
	for floor_index: int in range(2, MineTravel.FOREST_FLOORS + 1):
		if GameState.world.has(camp_flag(floor_index)):
			deepest = floor_index
	return deepest


static func camp_flag(floor_index: int) -> StringName:
	return StringName("camp_%d" % floor_index)


func is_lit() -> bool:
	return floor_number == 1 or is_done()


func _use(_actor: Node2D) -> void:
	if floor_number == 1:
		var target: int = deepest_camp()
		if target == 0 and not GameState.world.has(SEAL_CAMP):
			EventBus.toast_requested.emit(tr(&"TOAST_CAMP_NONE"))
			return
		EventBus.sfx_requested.emit(&"hearth_kindle")
		MineTravel.next_forest_floor = target
		if GameState.world.has(SEAL_CAMP):
			MineTravel.next_forest_floor = MineTravel.FOREST_FLOORS
			MineTravel.next_room = SEAL_ROOM
		SceneRouter.go_to(SceneRouter.FOREST, &"lift")
		return
	if not is_done():
		EventBus.toast_requested.emit(tr(&"TOAST_CAMP_LIT"))
		EventBus.sfx_requested.emit(&"hearth_kindle")
		mark_done()
		return
	SceneRouter.go_to(SceneRouter.TAVERN, &"front_door")


func _draw() -> void:
	if ArtStyle.draw(self, "res://assets/environments/forest/env_campfire_%s.png" % ("lit" if is_lit() else "out"), Vector2(-20, -29)):
		return
	for i: int in 3:
		var angle: float = i * TAU / 3.0 + 0.4
		draw_line(Vector2.from_angle(angle) * 8.0, -Vector2.from_angle(angle) * 8.0, Color(0.35, 0.25, 0.18), 3.0)
	draw_circle(Vector2.ZERO, 9.0, Color(0.3, 0.28, 0.27), false, 2.0)
	if is_lit():
		draw_circle(Vector2(0, -3), 22.0, Color(1.0, 0.6, 0.25, 0.15))
		draw_colored_polygon(PackedVector2Array([Vector2(-5, 2), Vector2(0, -12), Vector2(5, 2)]), Color(1.0, 0.6, 0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(-2, 2), Vector2(0, -6), Vector2(2, 2)]), Color(1.0, 0.9, 0.5))
	else:
		draw_circle(Vector2(0, -1), 3.0, Color(0.2, 0.18, 0.17))
