class_name ProcessionLamp
extends WorldProp
## Đèn Rước (C6, RUINS_DESIGN.md §1.2): a tall lamp post of the procession road, the Ruins' lift and
## campfire. The one at the city gate (`order` 1, always lit) takes Maren to the deepest lamp she
## lit; any other is lit by its first use (`flag_id`, kept for good) and then takes her home.

## Every lamp of the Ruins by depth: [flag, floor, room]. Kept here so the gate lamp knows where the
## others stand without loading their floors (a test checks it against the floor data). D3: flags with a
## t in them are lamps of the three old floors; whoever lit one finds it burning at the same place.
const ROAD: Array[Array] = [
	[&"", 1, &"V1-01"],
	[&"lamp_t1_11", 1, &"V1-14"],
	[&"lamp_v2_01", 2, &"V2-01"],
	[&"lamp_t2_01", 3, &"V3-01"],
	[&"lamp_v4_01", 4, &"V4-01"],
	[&"lamp_t3_01", 5, &"V5-01"],
	[&"lamp_t3_10", 5, &"V5-12"],
]
const ART: String = "res://assets/environments/ruins/env_ruins_lamp_%s.png"

@export var floor_number: int = 1
@export var room_id: StringName = &""
@export var order: int = 1


func _init() -> void:
	body_size = Vector2(12, 8)
	prompt_key = &"PROMPT_PROCESSION_LAMP"


func _ready() -> void:
	super._ready()
	Vfx.make_emissive(self)
	LightPool.attach(self, Vector2(0, -30), 60.0, Vfx.FIRE_ORANGE, 0.65, is_lit)


## The deepest lit lamp as [flag, floor, room], or empty when only the gate lamp burns.
static func deepest_lit() -> Array:
	var deepest: Array = []
	for lamp: Array in ROAD:
		if lamp[0] != &"" and GameState.world.has(lamp[0]):
			deepest = lamp
	return deepest


func is_lit() -> bool:
	return order == 1 or is_done()


func _use(_actor: Node2D) -> void:
	if order == 1:
		var lamp: Array = deepest_lit()
		if lamp.is_empty():
			EventBus.toast_requested.emit(tr(&"TOAST_LAMP_NONE"))
			return
		EventBus.sfx_requested.emit(&"hearth_kindle")
		MineTravel.next_ruins_floor = lamp[1]
		MineTravel.next_room = lamp[2]
		SceneRouter.go_to(SceneRouter.RUINS, &"lift")
		return
	if not is_done():
		EventBus.toast_requested.emit(tr(&"TOAST_LAMP_LIT"))
		EventBus.sfx_requested.emit(&"hearth_kindle")
		mark_done()
		return
	SceneRouter.go_to(SceneRouter.TAVERN, &"front_door")


func _draw() -> void:
	if ArtStyle.draw(self, ART % ("lit" if is_lit() else "dark"), Vector2(-16, -58)):
		return
	draw_rect(Rect2(-2, -38, 4, 40), Color(0.55, 0.55, 0.6))
	draw_rect(Rect2(-6, -48, 12, 12), Color(0.35, 0.35, 0.42), false, 2.0)
	draw_circle(Vector2(0, -42), 4.0, Color(1.0, 0.65, 0.25) if is_lit() else Color(0.2, 0.2, 0.25))
