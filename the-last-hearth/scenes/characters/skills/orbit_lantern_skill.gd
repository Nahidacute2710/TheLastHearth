extends SkillAction
## "Đèn Bay" (D1): small lanterns circle Maren and burn what they touch; pressed again, they fly
## where she aims. A "Năm Đèn": five, wider. B "Đèn Về": they come back once and circle again.
## Ash Step while they circle sends them all along the dash ("Đèn Xuyên Tro").

const COUNT: int = 3
const RADIUS: float = 26.0
const WIDE_COUNT: int = 5
const WIDE_RADIUS: float = 38.0
const TIME: float = 7.0
const SPIN: float = 4.2
const TOUCH: float = 9.0
const TOUCH_EVERY: float = 0.6
const TOUCH_BURN: float = 1.2
const FLY_SPEED: float = 270.0
const FLY_RANGE: float = 150.0
const FLY_DAMAGE: int = 2
const FLY_CRACK: float = 8.0
const HEIGHT: Vector2 = Vector2(0, -12)

enum Stage { ORBIT, FLYING, RETURNING, GONE }

var time_left: float = 0.0
## Each lantern: {"stage", "at", "dir", "far", "hit": Array[Enemy], "delay"}.
var lanterns: Array[Dictionary] = []
var launches: int = 0
var _spin: float = 0.0
var _touched: Dictionary[int, float] = {}
var _light: PointLight2D = null


func _ready() -> void:
	top_level = true
	z_index = 2
	Vfx.make_emissive(self)
	EventBus.ash_stepped.connect(_on_ash_step)


func activate(_direction: Vector2) -> bool:
	lanterns.clear()
	launches = 0
	for i: int in WIDE_COUNT if is_branch(SkillLoadout.BRANCH_A) else COUNT:
		lanterns.append({"stage": Stage.ORBIT, "at": player.global_position, "dir": Vector2.ZERO, "far": 0.0, "hit": [], "delay": 0.0})
	time_left = TIME
	if Vfx.enabled() and _light == null:
		_light = Vfx.steady_light(self, Vector2.ZERO, Vfx.FIRE_YELLOW, 70.0, 0.55)
	EventBus.sfx_requested.emit(&"hearth_kindle")
	return true


func count_in(stage: Stage) -> int:
	return lanterns.filter(func(one: Dictionary) -> bool: return one["stage"] == stage).size()


func can_chain() -> bool:
	return time_left > 0.0 and count_in(Stage.ORBIT) > 0


func chain(direction: Vector2) -> bool:
	var aim: Vector2 = direction if direction.length() > 1.0 else (direction if direction != Vector2.ZERO else Vector2.RIGHT) * FLY_RANGE
	_launch(aim, 0.06)
	# They leave the ring from three sides and meet where she aims.
	var meet: Vector2 = player.global_position + aim.normalized() * clampf(aim.length(), 50.0, FLY_RANGE)
	for one: Dictionary in lanterns:
		if one["stage"] == Stage.FLYING:
			one["dir"] = (one["at"] as Vector2).direction_to(meet)
	return true


func cancel() -> void:
	time_left = 0.0
	lanterns.clear()
	if _light != null:
		_light.queue_free()
		_light = null
	queue_redraw()


func _launch(direction: Vector2, gap: float) -> void:
	launches += 1
	var n: int = 0
	for one: Dictionary in lanterns:
		if one["stage"] == Stage.ORBIT:
			one["stage"] = Stage.FLYING
			one["dir"] = direction.normalized()
			one["far"] = 0.0
			one["hit"] = []
			one["delay"] = gap * n
			n += 1
	EventBus.sfx_requested.emit(&"knife_throw")


func _on_ash_step(direction: Vector2) -> void:
	if can_chain():
		_launch(direction, 0.0)
		Reactions.happened(Reactions.LANTERN_VOLLEY, player.global_position)
		# Side by side, a wall of light along the dash.
		var side: Vector2 = direction.orthogonal()
		for i: int in lanterns.size():
			lanterns[i]["at"] = player.global_position + side * (i - (lanterns.size() - 1) * 0.5) * 13.0


func _tick(delta: float) -> void:
	if lanterns.is_empty():
		return
	time_left -= delta
	_spin += SPIN * delta
	global_position = player.global_position
	for id: int in _touched.keys():
		_touched[id] -= delta
		if _touched[id] <= 0.0:
			_touched.erase(id)
	var radius: float = WIDE_RADIUS if lanterns.size() > COUNT else RADIUS
	for i: int in lanterns.size():
		var one: Dictionary = lanterns[i]
		var home: Vector2 = player.global_position + Vector2.from_angle(_spin + TAU * i / lanterns.size()) * radius * Vector2(1.0, 0.75)
		match one["stage"]:
			Stage.ORBIT:
				one["at"] = home
				if time_left <= 0.0:
					one["stage"] = Stage.GONE
				_touch(one, false)
			Stage.FLYING:
				one["delay"] -= delta
				if one["delay"] > 0.0:
					continue
				one["at"] += (one["dir"] as Vector2) * FLY_SPEED * delta
				one["far"] += FLY_SPEED * delta
				_touch(one, true)
				if one["far"] >= FLY_RANGE or _in_wall(one["at"]):
					one["stage"] = Stage.RETURNING if is_branch(SkillLoadout.BRANCH_B) and launches <= 2 and time_left > 0.0 else Stage.GONE
					one["hit"] = []
					if one["stage"] == Stage.GONE and Vfx.enabled():
						SkillFx.sparks(player.get_parent(), one["at"], Vector2.UP, 6, 180.0)
			Stage.RETURNING:
				one["at"] = (one["at"] as Vector2).move_toward(home, FLY_SPEED * 1.2 * delta)
				_touch(one, true)
				if (one["at"] as Vector2).distance_to(home) < 4.0:
					one["stage"] = Stage.ORBIT
	Reactions.touch_with_fire(get_tree(), player.global_position, 1.0)
	if count_in(Stage.GONE) == lanterns.size():
		cancel()
	queue_redraw()


func _touch(one: Dictionary, flying: bool) -> void:
	for enemy: Enemy in enemies_near(get_tree(), one["at"], TOUCH):
		if flying:
			if (one["hit"] as Array).has(enemy):
				continue
			(one["hit"] as Array).append(enemy)
			var effects: HitEffects = HitEffects.new()
			effects.burn = 2.0
			effects.crack = FLY_CRACK
			CombatArea.hit(enemy.get_hurtbox(), FLY_DAMAGE, one["at"] - (one["dir"] as Vector2) * 8.0, 60.0, player, effects)
		elif not _touched.has(enemy.get_instance_id()):
			_touched[enemy.get_instance_id()] = TOUCH_EVERY
			var soft: HitEffects = HitEffects.new()
			soft.burn = TOUCH_BURN
			CombatArea.hit(enemy.get_hurtbox(), 1, player.global_position, 50.0, player, soft)


func _in_wall(at: Vector2) -> bool:
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = 1
	return not player.get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func _draw() -> void:
	for one: Dictionary in lanterns:
		if one["stage"] == Stage.GONE:
			continue
		var at: Vector2 = to_local(one["at"]) + HEIGHT
		if one["stage"] != Stage.ORBIT:
			for i: int in 6:
				draw_circle(at - (one["dir"] as Vector2) * (4.0 + i * 5.0), 3.0 - i * 0.45, Color(Vfx.glow(Vfx.FIRE_ORANGE, 1.4), 0.55 - i * 0.08))
		draw_circle(at, 8.0, Color(Vfx.FIRE_YELLOW, 0.16))
		draw_rect(Rect2(at + Vector2(-3, -4), Vector2(6, 8)), Color(0.24, 0.15, 0.1))
		draw_rect(Rect2(at + Vector2(-2, -3), Vector2(4, 5)), Vfx.glow(Vfx.FIRE_YELLOW, 1.8))
		draw_rect(Rect2(at + Vector2(-1, -6), Vector2(2, 2)), Color(0.24, 0.15, 0.1))
