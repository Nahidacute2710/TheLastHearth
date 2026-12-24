class_name ImpactBurst
extends Node2D
## VFX batch V3: the impact frame of a hit, a burst of short rays from the point of contact,
## bigger for heavier blows (`weight` 0..1). It sits with the entities, so the logic hit-stop
## (Level.hit_stop) freezes it on its first frame: the blow "holds" visually for exactly the
## existing hit-stop time, no new timing. The enemy's own white silhouette is its hurt flash.
## In group "impact_burst" while alive (tests).

const LIFE: float = 0.12
const RAYS_LIGHT: int = 5
const RAYS_HEAVY: int = 9

var weight: float = 0.3
var direction: Vector2 = Vector2.RIGHT
var color: Color = Color.WHITE

var _age: float = 0.0
var _angles: PackedFloat32Array = PackedFloat32Array()
var _lengths: PackedFloat32Array = PackedFloat32Array()


static func spawn(parent: Node, at: Vector2, hit_direction: Vector2, hit_weight: float, armored: bool) -> ImpactBurst:
	if not Vfx.enabled() or parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var burst: ImpactBurst = ImpactBurst.new()
	burst.weight = clampf(hit_weight, 0.0, 1.0)
	burst.direction = hit_direction.normalized() if hit_direction != Vector2.ZERO else Vector2.RIGHT
	burst.color = Vfx.glow(Vfx.FIRE_YELLOW, 1.6) if armored else Vfx.glow(Vfx.ASH_WHITE, 1.5)
	burst.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	parent.add_child(burst)
	return burst


func _ready() -> void:
	Vfx.make_unshaded(self)
	add_to_group(&"impact_burst")
	z_as_relative = false
	z_index = Vfx.Z_FX
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(position)
	var count: int = int(lerpf(RAYS_LIGHT, RAYS_HEAVY, weight))
	if GameSettings.flashes_reduced:
		count = maxi(count / 2, 3)
	for i: int in count:
		# Most rays fly on along the blow, a few splash back.
		var spread: float = rng.randf_range(-1.1, 1.1) if i % 3 != 0 else rng.randf_range(-PI, PI)
		_angles.append(direction.angle() + spread)
		_lengths.append(rng.randf_range(5.0, 9.0) * (1.0 + weight))


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_age / LIFE, 0.0, 1.0)
	var alpha: float = 1.0 - t
	if GameSettings.flashes_reduced:
		alpha *= 0.6
	for i: int in _angles.size():
		var along: Vector2 = Vector2.from_angle(_angles[i])
		var start: Vector2 = along * (2.0 + 6.0 * t)
		var end: Vector2 = start + along * _lengths[i] * (1.0 - 0.5 * t)
		draw_line(start.round(), end.round(), Color(color, alpha), 1.0 + weight)
	if t < 0.5 and not GameSettings.flashes_reduced:
		draw_circle(Vector2.ZERO, 2.0 + 3.0 * weight, Color(color, alpha))
