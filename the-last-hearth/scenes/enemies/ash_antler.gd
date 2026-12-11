class_name AshAntler
extends HollowForeman
## Boss of the Ash Forest (R4): the Ash Antler, a giant deer whose antlers burn. Same fight frame as
## the Hollow Foreman (arena, super armor, boss bar, phase 2 below half health), with its own attacks:
## - Antler sweep (player close): a sector on the ground toward the player, then the antlers sweep it.
## - Charge (player far, clear line): a line shows the path; running into a tree or wall stuns it.
## - Call (on a cooldown): circles show where 2 Ash Wolves come in, on different flanks.
## Its antlers light the dark around it (an Ash Fog light). Phase 2: the fog thickens (Maren sees
## less) and only the antler fire lights the room.
## First kill: Ash Wood, a letter part and the heal-on-kill recipe (GameState.record_antler_kill).

const LIGHT_ID: StringName = &"ash_antler"
## Where the antler fire sits, from the feet (px).
const LIGHT_OFFSET: Vector2 = Vector2(0.0, -40.0)
const SWEEP_POINTS: int = 12

## Radius of the antler light in phase 1 and 2 (px) 🧪.
@export var light_radius: float = 84.0
@export var phase2_light_radius: float = 64.0
## Fog thickness in phase 2 (Maren's sight radius is multiplied by it) 🧪.
@export var phase2_fog_thickness: float = 0.6

var _sweep_angle: float = 0.0
var _next_wolf_slot: int = 0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var fog: AshFog = _get_fog()
	if fog != null and not is_dead():
		fog.set_light(LIGHT_ID, global_position + LIGHT_OFFSET, get_light_radius())


func get_light_radius() -> float:
	return phase2_light_radius if phase >= 2 else light_radius


## Direction (radians) of the current or last antler sweep.
func get_sweep_angle() -> float:
	return _sweep_angle


func _setup_slam_shape() -> void:
	var half: float = deg_to_rad(_boss.slam_arc_degrees) * 0.5
	var points: PackedVector2Array = [Vector2.ZERO]
	for i: int in SWEEP_POINTS + 1:
		points.append(Vector2.from_angle(lerpf(-half, half, float(i) / SWEEP_POINTS)) * _boss.slam_radius)
	var sector: ConvexPolygonShape2D = ConvexPolygonShape2D.new()
	sector.points = points
	(_slam_hitbox.get_node("CollisionShape2D") as CollisionShape2D).shape = sector


func _show_slam_telegraph() -> void:
	var toward: Vector2 = global_position.direction_to(target.global_position) if target != null else Vector2.RIGHT
	_sweep_angle = (toward if toward != Vector2.ZERO else Vector2.RIGHT).angle()
	_slam_hitbox.rotation = _sweep_angle
	var half: float = deg_to_rad(_boss.slam_arc_degrees) * 0.5
	_marker.show_sector(_slam_hitbox.position, _boss.slam_radius, _sweep_angle - half, _sweep_angle + half)


func _enter_phase2() -> void:
	var fog: AshFog = _get_fog()
	if fog != null:
		fog.thickness_factor = phase2_fog_thickness


func _prepare_minion(minion: Enemy) -> void:
	var wolf: AshWolf = minion as AshWolf
	if wolf != null:
		wolf.pack_slot = _next_wolf_slot % AshWolf.SLOT_ANGLES.size()
		_next_wolf_slot += 1


func _record_kill() -> bool:
	return GameState.record_antler_kill(_boss.first_kill_letter_key)


func _on_died() -> void:
	var fog: AshFog = _get_fog()
	if fog != null:
		fog.set_light(LIGHT_ID, Vector2.ZERO, 0.0)
		fog.thickness_factor = 1.0
	super._on_died()


func _get_fog() -> AshFog:
	var forest: AshForest = SceneRouter.get_current_level() as AshForest
	return forest.get_fog() if forest != null and forest.is_ancestor_of(self) else null
