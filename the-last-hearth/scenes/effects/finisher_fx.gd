class_name FinisherFx
extends Node2D
## D2 (COMBAT_V2.md §8.4): one picture per finisher, twelve in all, so each reads at a glance. Drawn in
## the world where the blow went out, turned with it (x = forward); the hitbox does the hitting.
## The forge branch colours the edges. Only with "Đồ họa: Mới" (Vfx.enabled).

const LIFE: Dictionary[StringName, float] = {
	&"FIN_PICK_1": 0.3, &"FIN_PICK_2": 0.45, &"FIN_PICK_3": 0.55,
	&"FIN_CLEAVER_1": 0.36, &"FIN_CLEAVER_2": 0.24, &"FIN_CLEAVER_3": 0.16,
	&"FIN_HAMMER_1": 0.34, &"FIN_HAMMER_2": 0.42, &"FIN_HAMMER_3": 0.6,
	&"FIN_AXE_1": 0.36, &"FIN_AXE_2": 0.42, &"FIN_AXE_3": 0.45,
}
const INK: Color = Color(0.07, 0.05, 0.06)

var id: StringName = &""
var radius: float = 20.0
var reach: float = 16.0
var edge: Color = Color.WHITE
## Which blow of a repeated finisher this is (turns the picture a little each time).
var count: int = 0
var last: bool = false

var _age: float = 0.0


static func spawn(parent: Node, pivot: Node2D, step: AttackStep, hit_radius: float, branch: StringName, blow: int, is_last: bool) -> FinisherFx:
	if parent == null or not Vfx.enabled() or not LIFE.has(step.name_key):
		return null
	var fx: FinisherFx = FinisherFx.new()
	fx.id = step.name_key
	fx.radius = hit_radius
	fx.reach = step.reach
	fx.count = blow
	fx.last = is_last
	fx.edge = WeaponBranchLook.tint(branch, Color(1.0, 0.86, 0.5) if not String(step.name_key).contains("CLEAVER") else Vfx.HUSH_BRIGHT)
	fx.z_as_relative = false
	fx.z_index = Vfx.Z_FX
	Vfx.make_unshaded(fx)
	parent.add_child(fx)
	fx.global_position = pivot.global_position
	fx.rotation = pivot.global_rotation
	fx.reset_physics_interpolation()
	return fx


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= LIFE[id]:
		queue_free()


func _draw() -> void:
	var t: float = clampf(_age / LIFE[id], 0.0, 1.0)
	var fade: float = 1.0 - t * t
	match id:
		&"FIN_PICK_1":
			_hook(t, fade)
		&"FIN_PICK_2":
			_coal_fan(t, fade)
		&"FIN_PICK_3":
			_stake(t, fade)
		&"FIN_CLEAVER_1":
			_cut_through(t, fade)
		&"FIN_CLEAVER_2":
			_leaf_whirl(t, fade)
		&"FIN_CLEAVER_3":
			_boning(t, fade)
		&"FIN_HAMMER_1":
			_shoulder(t, fade)
		&"FIN_HAMMER_2":
			_full_turn(t, fade)
		&"FIN_HAMMER_3":
			_from_the_top(t, fade)
		&"FIN_AXE_1":
			_leap(t, fade)
		&"FIN_AXE_2":
			_reap(t, fade)
		&"FIN_AXE_3":
			_fell(t, fade)


## A blade shape from `a` to `b`, fat in the middle: outline, body, bright core.
func _blade(a: Vector2, b: Vector2, width: float, color: Color, alpha: float) -> void:
	var side: Vector2 = (b - a).orthogonal().normalized()
	if a.distance_to(b) < 2.0 or width < 0.6:
		return
	var middle: Vector2 = a.lerp(b, 0.6)
	draw_colored_polygon(PackedVector2Array([a, middle + side * (width + 1.5), b, middle - side * (width + 1.5)]), Color(INK, alpha * 0.8))
	draw_colored_polygon(PackedVector2Array([a, middle + side * width, b, middle - side * width]), Color(Vfx.glow(color, 1.4), alpha))
	draw_line(a.lerp(b, 0.15), a.lerp(b, 0.92), Color(Vfx.glow(Vfx.MEMORY, 1.6), alpha), maxf(width * 0.4, 1.0))


## A crescent between two angles, thick in the middle.
func _crescent(at: Vector2, r: float, from: float, to: float, width: float, color: Color, alpha: float) -> void:
	const N: int = 16
	for i: int in N:
		var t: float = (i + 0.5) / N
		var w: float = width * sin(t * PI)
		if w < 0.8:
			continue
		draw_arc(at, r, lerpf(from, to, float(i) / N), lerpf(from, to, float(i + 1) / N) + 0.02 * signf(to - from), 3, Color(color, alpha), w)


## Hook and hop: the point catches and pulls: a hook that closes toward her.
func _hook(t: float, fade: float) -> void:
	var far: float = reach + radius
	_crescent(Vector2(far * 0.55, 0), far * 0.5, -2.2, lerpf(-2.2, 1.3, ease(t, 0.4)), 7.0, Vfx.glow(edge, 1.4), fade)
	for i: int in 3:
		var y: float = -9.0 + i * 9.0
		draw_line(Vector2(-6.0 - t * 26.0, y), Vector2(8.0 - t * 14.0, y), Color(Vfx.ASH_LIGHT, fade * 0.7), 2.0)


## Coal fan: half a turn of embers thrown outward.
func _coal_fan(t: float, fade: float) -> void:
	var r: float = radius * lerpf(0.5, 1.25, ease(t, 0.35))
	_crescent(Vector2.ZERO, r * 0.8, -1.75, 1.75, r * 0.5, Vfx.glow(Vfx.EMBER_RED, 1.3), fade * 0.55)
	_crescent(Vector2.ZERO, r, -1.7, 1.7, 6.0, Vfx.glow(edge, 1.5), fade)
	for i: int in 22:
		var angle: float = -1.7 + 3.4 * i / 21.0
		var far: float = r * (0.7 + 0.55 * fmod(i * 0.618, 1.0)) + t * 10.0
		var size: float = (3.0 if i % 3 == 0 else 2.0) * (1.0 - t * 0.5)
		draw_rect(Rect2((Vector2.from_angle(angle) * far - Vector2.ONE * size * 0.5).round(), Vector2.ONE * size), Color(Vfx.glow(Vfx.FIRE_YELLOW if i % 2 == 0 else Vfx.FIRE_ORANGE, 1.7), fade))


## Drive the stake: straight down, one bright spike and the floor splitting round it.
func _stake(t: float, fade: float) -> void:
	var at: Vector2 = Vector2(reach, 0)
	_split(at, radius * 2.3, 7, t, fade)
	var up: Vector2 = Vector2.UP.rotated(-rotation)
	var fall: float = clampf(t / 0.16, 0.0, 1.0)
	_blade(at + up * (46.0 - 14.0 * fall), at + up * 2.0 * (1.0 - fall), 5.0 * (1.0 - t), edge, fade)
	if t > 0.1:
		draw_arc(at, radius * lerpf(0.4, 1.7, ease(t, 0.4)), 0.0, TAU, 28, Color(Vfx.glow(Vfx.FIRE_CORE, 1.3), fade * 0.8), 2.0)


## Cut through: one long silver line the way she went, with ghosts of the edge.
func _cut_through(t: float, fade: float) -> void:
	var far: float = 58.0 * ease(clampf(t / 0.35, 0.0, 1.0), 0.5)
	for i: int in 3:
		var y: float = (i - 1) * 6.0
		_blade(Vector2(-6.0 + absf(y) * 2.0 + t * 24.0, y), Vector2(maxf(far - absf(y) * 2.0, 4.0), y * 0.4), (4.5 if i == 1 else 2.0) * (1.0 - t * 0.7), edge if i == 1 else Vfx.HUSH_MAGIC, fade)


## Leaf whirl: thin leaves of steel turning round her, each blow a little further on.
func _leaf_whirl(t: float, fade: float) -> void:
	for i: int in 6:
		var angle: float = TAU * i / 6.0 + count * 0.55 + t * 2.6
		var from: Vector2 = Vector2.from_angle(angle) * radius * 0.55
		_blade(from, Vector2.from_angle(angle + 0.85) * (radius + 4.0), 3.0 * (1.0 - t * 0.5), edge, fade)


## Boning: quick crossing cuts on one spot; the last one is a big golden cross.
func _boning(t: float, fade: float) -> void:
	var at: Vector2 = Vector2(reach + 2.0, 0)
	if last:
		for s: float in [-1.0, 1.0]:
			var way: Vector2 = Vector2.from_angle(0.75 * s) * 22.0
			_blade(at - way, at + way, 4.5 * (1.0 - t * 0.6), Vfx.GOLD, fade)
		return
	var turn: Vector2 = Vector2.from_angle(-1.1 + count * 1.25) * 15.0
	_blade(at - turn, at + turn, 2.6, edge, fade)


## Shoulder: blunt fronts pushing forward, dust rolling behind.
func _shoulder(t: float, fade: float) -> void:
	for i: int in 3:
		var x: float = 10.0 + t * 34.0 - i * 9.0
		_crescent(Vector2(x - 14.0, 0), 20.0, -1.0, 1.0, 7.0 - i * 2.0, Vfx.glow(edge if i == 0 else Vfx.STONE_LIGHT, 1.2), fade * (1.0 - i * 0.28))
	for i: int in 8:
		var spot: Vector2 = Vector2(-10.0 - fmod(i * 7.3, 22.0) - t * 8.0, -11.0 + fmod(i * 5.7, 22.0))
		draw_circle(spot.round(), 2.0 + 3.0 * t + i % 2, Color(Vfx.ASH, fade * 0.45))


## Full turn: a heavy wheel of stone and dust.
func _full_turn(t: float, fade: float) -> void:
	var turn: float = lerpf(0.0, TAU * 1.1, ease(clampf(t / 0.5, 0.0, 1.0), 0.6))
	draw_circle(Vector2.ZERO, radius, Color(Vfx.ASH_LIGHT, fade * 0.12))
	_crescent(Vector2.ZERO, radius * 0.82, turn - 3.6, turn, 13.0, Color(0.55, 0.5, 0.48), fade * 0.7)
	_crescent(Vector2.ZERO, radius * 0.98, turn - 2.6, turn, 6.0, Vfx.glow(edge, 1.3), fade)
	for i: int in 14:
		var angle: float = TAU * i / 14.0
		if angle > turn:
			continue
		draw_rect(Rect2((Vector2.from_angle(angle) * (radius + 3.0 + t * 16.0)).round(), Vector2(3, 3) if i % 2 == 0 else Vector2(2, 2)), Color(Vfx.STONE_LIGHT, fade))


## From the top: everything on one point: a pillar of dust, two rings, a broken floor.
func _from_the_top(t: float, fade: float) -> void:
	var at: Vector2 = Vector2(reach, 0)
	_split(at, radius * 2.9, 10, t, fade)
	var up: Vector2 = Vector2.UP.rotated(-rotation)
	var side: Vector2 = up.orthogonal()
	var high: float = 54.0 * (1.0 - t)
	draw_colored_polygon(PackedVector2Array([at - side * 11.0 * (1.0 - t), at - side * 3.0 + up * (high + 2.0), at + side * 3.0 + up * (high + 2.0), at + side * 11.0 * (1.0 - t) + up * 0.5]), Color(Vfx.ASH_LIGHT, fade * 0.4))
	for i: int in 5:
		var x: float = (i - 2) * 3.0 * (1.0 - t)
		draw_line(at + side * x * 1.6, at + side * x * 0.4 + up * high * (1.0 - 0.12 * absf(i - 2)), Color(Vfx.glow(edge, 1.3), fade * 0.7), 1.5)
	for i: int in 2:
		draw_arc(at, radius * lerpf(0.4, 2.4 - i * 0.8, ease(t, 0.35)), 0.0, TAU, 32, Color(Vfx.glow(Vfx.FIRE_CORE, 1.3) if i == 0 else Vfx.ASH_LIGHT, fade), 4.0 - i * 2.0)


## Leap: the blade comes over her head and down in front.
func _leap(t: float, fade: float) -> void:
	var up: Vector2 = Vector2.UP.rotated(-rotation)
	var bend: float = 1.0 if up.x * 0.0 + up.y <= 0.0 else -1.0
	var from: float = -2.9 * bend
	_crescent(Vector2(8, 0), 25.0, from, lerpf(from, 0.35 * bend, ease(clampf(t / 0.45, 0.0, 1.0), 0.6)), 12.0, Vfx.glow(edge, 1.25), fade)
	if t > 0.35:
		_split(Vector2(reach + 14.0, 0), 20.0, 5, t, fade)


## Reap: the ring closes on her and brings them along.
func _reap(t: float, fade: float) -> void:
	var r: float = radius * lerpf(1.2, 0.35, ease(t, 1.6))
	for i: int in 4:
		var angle: float = i * TAU / 4.0 - t * 4.0
		_crescent(Vector2.ZERO, r, angle, angle + 1.35, 8.0, Vfx.glow(edge, 1.2), fade)
	for i: int in 12:
		var way: Vector2 = Vector2.from_angle(TAU * i / 12.0 - t * 1.5)
		draw_line(way * (r + 14.0), way * (r + 5.0), Color(Vfx.ASH_LIGHT, fade * 0.8), 1.5)


## Fell the trunk: a small notch, then the wedge that brings it down.
func _fell(t: float, fade: float) -> void:
	var at: Vector2 = Vector2(reach + 4.0, 0)
	_blade(at + Vector2(-20, -20), at + Vector2(6, 4), 5.0 * (1.0 - t * 0.5), edge, fade)
	if last:
		_blade(at + Vector2(-20, 20), at + Vector2(8, -4), 7.0 * (1.0 - t * 0.5), Vfx.FIRE_YELLOW, fade)
		_split(at, radius * 2.0, 6, t, fade)
		for i: int in 7:
			var chip: Vector2 = at + Vector2.from_angle(-2.4 + i * 0.8) * (6.0 + t * 26.0)
			draw_rect(Rect2(chip.round(), Vector2(4, 2)), Color(0.72, 0.52, 0.33, fade))


## Jagged cracks out of `at`, dark with a hot heart.
func _split(at: Vector2, far: float, arms: int, t: float, fade: float) -> void:
	var grown: float = far * ease(clampf(t / 0.25, 0.0, 1.0), 0.5)
	for i: int in arms:
		var angle: float = TAU * i / arms + 0.3 * sin(i * 2.7)
		var points: PackedVector2Array = [at]
		for k: int in range(1, 4):
			points.append(at + Vector2.from_angle(angle + 0.28 * sin(i * 5.1 + k * 2.3)) * grown * (0.75 + 0.25 * sin(i * 3.3)) * k / 3.0)
		draw_polyline(points, Color(INK, fade), 4.0)
		draw_polyline(points, Color(Vfx.glow(Vfx.FIRE_ORANGE, 1.5), fade * (1.0 - t * 0.6)), 1.5)
