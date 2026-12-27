class_name RiteCircle
extends Node2D
## D3: the rite round the Hollow Celebrant: six Hearthkeepers on an ellipse, each holding one arc of
## the ring of fire and one thread of it that runs to the Celebrant (his cover). Two of them wake each
## phase. Called back by the lantern, one lets go: his arc and his thread go out, and where he stood a
## small honest flame stays, whose light lets no ash through (`is_safe`). Struck down instead, his arc
## goes out but the Celebrant takes the thread for himself.
## Also the four name pillars of the last phase. Built by the boss on its first frame.

## Maren called one back (his post).
signal let_go(post: int)

const KEEPER_SCENE: PackedScene = preload("res://scenes/enemies/celebrant/rite_keeper.tscn")
const COUNT: int = 6
const RADII: Vector2 = Vector2(236.0, 148.0)
const PILLARS: Array[Vector2] = [Vector2(-78, -50), Vector2(78, -50), Vector2(78, 58), Vector2(-78, 58)]
## Half the thickness of the burning ring (px) and how long one touch lasts.
const BAND: float = 9.0
const TICK: float = 0.9
## Seconds in the flames before they catch: a roll that ends on the edge can still be walked off.
const CATCH: float = 0.2
## D6: after any blow the ring only gives her back for this long, it does not burn as well.
const SPARE: float = 1.6
const LIGHT_RADIUS: float = 40.0
const ARC_STEPS: int = 14
## Where a woken keeper steps to, and how far from the middle he may go (shares of the ellipse).
const STEP_IN: float = 0.68
const COURT: float = 0.74
## The ring rises only when Maren stands inside it.
const RISE_TIME: float = 1.0

const KEPT_FLAG: StringName = &"rite_names_kept"
const KEPT_MOST: int = 2
const KEPT_POSTS: Array[int] = [1, 4]

enum Post { HELD, FREED, TAKEN }

var keepers: Array = []
var posts: Array[int] = []
var pillars: Array[NamePillar] = []
## 0 = embers, 1 = burning.
var risen: float = 0.0
var over: bool = false
var player: Node2D = null
var boss: Enemy = null
## The keeper he drinks from now (-1 = none): that thread swells.
var drawn_post: int = -1

var _time: float = 0.0
var _tick_left: float = 0.0
var _heat: float = 0.0
var _spare_left: float = 0.0


func _ready() -> void:
	add_to_group(&"rite_circle")
	z_index = 1
	Vfx.make_unshaded(self)


static func angle_of(post: int) -> float:
	return -PI * 0.5 + TAU * (post + 0.5) / COUNT


func build(center: Vector2, who: Enemy) -> void:
	boss = who
	global_position = center
	for i: int in COUNT:
		posts.append(Post.HELD)
		var keeper: RiteKeeper = KEEPER_SCENE.instantiate() as RiteKeeper
		var own: EnemyData = keeper.data.duplicate() as EnemyData
		own.loot = []
		keeper.data = own
		keeper.post = i
		get_parent().add_child(keeper)
		keeper.global_position = post_spot(i)
		keeper.home_position = keeper.global_position
		keeper.face(keeper.global_position.direction_to(center))
		keeper.freed.connect(_on_freed.bind(i))
		keeper.get_health().died.connect(_on_died.bind(i))
		keepers.append(keeper)
		LightPool.attach(self, post_offset(i) + Vector2(0, -6), 84.0, Vfx.FIRE_ORANGE, 0.8, func() -> bool: return posts[i] == Post.FREED)
	_keep_places()
	for i: int in PILLARS.size():
		var pillar: NamePillar = NamePillar.create(i)
		get_parent().add_child(pillar)
		pillar.global_position = center + PILLARS[i]
		pillars.append(pillar)


## D4: a name given back is not taken again. Up to KEPT_MOST of those she freed in a fight she lost
## stay free, and their flames are already warm when she comes back.
func _keep_places() -> void:
	for i: int in mini(GameState.world.get_value(KEPT_FLAG), KEPT_MOST):
		var post: int = KEPT_POSTS[i]
		posts[post] = Post.FREED
		(keepers[post] as Node).queue_free()
		_warm(post).renew()


## The flame of somebody who let go: it warms her once in every phase (WarmSpot).
func _warm(post: int) -> WarmSpot:
	var fire: WarmSpot = WarmSpot.new()
	fire.look = &""
	fire.spent = true
	fire.position = post_offset(post) * STEP_IN
	add_child(fire)
	return fire


static func post_offset(post: int) -> Vector2:
	return Vector2.from_angle(angle_of(post)) * RADII


func post_spot(post: int) -> Vector2:
	return global_position + post_offset(post)


## The keeper of a post while he lives, else null (BUG-002: they come and go).
func keeper_at(post: int) -> RiteKeeper:
	var node: Variant = keepers[post]
	return node as RiteKeeper if is_instance_valid(node) and not (node as RiteKeeper).is_dead() else null


## Threads that still cover him: held by a keeper, or taken over by himself.
func threads() -> int:
	return posts.filter(func(p: int) -> bool: return p != Post.FREED).size()


func freed_count() -> int:
	return COUNT - threads()


func awake() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for i: int in COUNT:
		var keeper: RiteKeeper = keeper_at(i)
		if keeper != null and not keeper.holding:
			out.append(keeper)
	return out


func holding() -> Array[int]:
	var out: Array[int] = []
	for i: int in COUNT:
		var keeper: RiteKeeper = keeper_at(i)
		if keeper != null and keeper.holding:
			out.append(i)
	return out


## Wakes up to `count` more, the ones nearest to Maren last (she should see them coming).
func wake(count: int) -> void:
	var list: Array[int] = holding()
	if player != null and is_instance_valid(player):
		list.sort_custom(func(a: int, b: int) -> bool:
			return post_spot(a).distance_to(player.global_position) > post_spot(b).distance_to(player.global_position))
	for i: int in mini(count, list.size()):
		var keeper: RiteKeeper = keeper_at(list[i])
		# He steps in from the fire: the fight is on open floor, not against the ring.
		CombatFx.ash_burst(get_parent(), keeper.global_position, 10.0)
		keeper.court = Rect2(global_position - RADII * COURT, RADII * COURT * 2.0)
		keeper.global_position = global_position + post_offset(list[i]) * STEP_IN
		keeper.reset_physics_interpolation()
		keeper.let_loose(player)


## Those still fighting go back to the fire (a new phase): nobody piles up on her.
func call_back() -> void:
	for node: Node2D in awake():
		var keeper: RiteKeeper = node as RiteKeeper
		if keeper.is_shattered():
			continue
		CombatFx.ash_burst(get_parent(), keeper.global_position, 10.0)
		keeper.global_position = post_spot(keeper.post)
		keeper.reset_physics_interpolation()
		keeper.hold_ring()
		keeper.face(keeper.global_position.direction_to(global_position))


## The rite is over: whoever still held may go.
func release_all() -> void:
	over = true
	drawn_post = -1
	for i: int in COUNT:
		var keeper: RiteKeeper = keeper_at(i)
		posts[i] = Post.FREED
		if keeper == null:
			continue
		FreedSoul.spawn(get_parent(), keeper)
		MemoryMote.spawn(get_parent(), keeper.global_position + Vector2(0, -20), 0.2 * i)
		keeper.queue_free()
	for pillar: NamePillar in pillars:
		if is_instance_valid(pillar):
			pillar.clear()
	queue_redraw()


func _on_freed(post: int) -> void:
	if over or posts[post] != Post.HELD:
		return
	posts[post] = Post.FREED
	_warm(post)
	if freed_count() > GameState.world.get_value(KEPT_FLAG):
		GameState.world.set_flag(KEPT_FLAG, freed_count())
	EventBus.sfx_requested.emit(&"lantern_relight")
	Vfx.flash_light(get_parent(), post_spot(post), Vfx.FIRE_ORANGE, 110.0, 1.2, 0.6)
	let_go.emit(post)


func _on_died(post: int) -> void:
	if not over and posts[post] == Post.HELD:
		posts[post] = Post.TAKEN


## Inside the light of a flame somebody gave back: ash does not come here.
func is_safe(at: Vector2) -> bool:
	for i: int in COUNT:
		if posts[i] == Post.FREED and post_spot(i).distance_to(at) <= LIGHT_RADIUS:
			return true
	return false


## The nearest such light, INF when there is none.
func nearest_light(at: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	for i: int in COUNT:
		if posts[i] == Post.FREED and (best == Vector2.INF or post_spot(i).distance_to(at) < best.distance_to(at)):
			best = post_spot(i)
	return best


## Which arc of the ring a point lies on (every arc is centred on its keeper).
static func arc_at(offset: Vector2) -> int:
	return posmod(floori((atan2(offset.y / RADII.y, offset.x / RADII.x) + PI * 0.5) / (TAU / COUNT)), COUNT)


## How far outside (+) or inside (-) the ring a point is, in px.
static func depth(offset: Vector2) -> float:
	var share: float = (offset / RADII).length()
	return (share - 1.0) * minf(RADII.x, RADII.y) if share > 0.01 else -RADII.y


## She has just been hurt.
func spare() -> void:
	_spare_left = SPARE


func burns_at(at: Vector2) -> bool:
	var offset: Vector2 = at - global_position
	return risen >= 1.0 and not over and absf(depth(offset)) <= BAND and is_arc_held(arc_at(offset))


## An arc burns only while its keeper stands there with his hands to it.
func is_arc_held(post: int) -> bool:
	var keeper: RiteKeeper = keeper_at(post)
	return posts[post] == Post.HELD and keeper != null and keeper.holding


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if player == null or not is_instance_valid(player) or boss == null or not is_instance_valid(boss):
		return
	var offset: Vector2 = player.global_position - global_position
	if risen > 0.0 or ((boss as BossEnemy).is_engaged() and depth(offset) < -BAND * 2.5):
		if risen == 0.0:
			EventBus.sfx_requested.emit(&"furnace_alarm")
		risen = minf(risen + delta / RISE_TIME, 1.0)
	_tick_left -= delta
	_spare_left -= delta
	_heat = _heat + delta if burns_at(player.global_position) else 0.0
	if _tick_left > 0.0 or _heat < CATCH:
		return
	# Thrown into it by a blow: caught and given back, one hurt is enough.
	if player is Player and ((player as Player).state == Player.State.KNOCKBACK or _spare_left > 0.0):
		_tick_left = TICK * 0.5
		(player as Player).shove(-offset.normalized() * 120.0)
		return
	var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(player)
	if hurtbox != null and not hurtbox.is_invulnerable():
		_tick_left = TICK
		# Always back toward the middle: the ring keeps her in, it does not throw her out.
		hurtbox.receive_hit(1, -offset.normalized() * 170.0, self)


func _draw() -> void:
	if over:
		return
	for i: int in COUNT:
		if posts[i] == Post.HELD:
			_draw_arc_fire(i)
		if posts[i] == Post.FREED:
			_draw_small_flame(post_offset(i))
		elif boss != null and is_instance_valid(boss) and not boss.is_dead() and not boss.kneeling and risen > 0.3:
			_draw_thread(i)


func _draw_arc_fire(post: int) -> void:
	var middle: float = angle_of(post)
	var half: float = PI / COUNT
	var burning: bool = is_arc_held(post)
	for s: int in ARC_STEPS:
		var foot: Vector2 = Vector2.from_angle(middle - half + 2.0 * half * (s + 0.5) / ARC_STEPS) * RADII
		draw_rect(Rect2(foot - Vector2(5, 1), Vector2(10, 3)), Color(Vfx.EMBER_RED, 0.5))
		if risen <= 0.0 or not burning:
			continue
		var tall: float = (9.0 + 4.0 * sin(_time * 8.0 + s * 1.7 + post)) * risen
		var lean: float = sin(_time * 6.0 + s) * 2.0
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-6, 1), foot + Vector2(lean, -tall), foot + Vector2(6, 1)]), Vfx.glow(Vfx.FIRE_ORANGE, 1.35))
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-3, 1), foot + Vector2(lean * 0.6, -tall * 0.55), foot + Vector2(3, 1)]), Vfx.glow(Vfx.FIRE_YELLOW, 1.45))


## The thread of fire from a keeper's hands to the Celebrant. Thin, along the floor.
func _draw_thread(post: int) -> void:
	var from: Vector2 = post_offset(post) + Vector2(0, -8)
	if posts[post] == Post.TAKEN:
		return  # his own now: seen as the count over his head
	var keeper: RiteKeeper = keeper_at(post)
	if keeper != null and not keeper.holding:
		from = to_local(keeper.global_position) + Vector2(0, -14)
	var to: Vector2 = to_local(boss.global_position) + Vector2(0, -26)
	var swell: bool = drawn_post == post
	var points: PackedVector2Array = []
	for s: int in 13:
		var t: float = s / 12.0
		points.append(from.lerp(to, t) + (to - from).orthogonal().normalized() * sin(t * 9.0 - _time * 5.0) * 3.0 * sin(PI * t) + Vector2(0, 12.0 * sin(PI * t)))
	draw_polyline(points, Color(Vfx.FIRE_ORANGE, (0.9 if swell else 0.26) * risen), 3.0 if swell else 1.0)
	for k: int in 4 if swell else 1:
		draw_circle(points[int(fmod(_time * (1.3 if swell else 0.4) + k * 0.25 + post * 0.17, 1.0) * 12.0)], 2.5 if swell else 1.5, Vfx.glow(Vfx.FIRE_YELLOW, 1.3))


func _draw_small_flame(at: Vector2) -> void:
	draw_circle(at, LIGHT_RADIUS, Color(Vfx.FIRE_YELLOW, 0.07))
	draw_arc(at, LIGHT_RADIUS + sin(_time * 2.4), 0.0, TAU, 40, Color(Vfx.FIRE_YELLOW, 0.55), 1.0)
	for k: int in 3:
		var tall: float = 10.0 - absf(k - 1) * 4.0 + 2.0 * sin(_time * 8.0 + k * 1.7)
		var foot: Vector2 = at + Vector2(-4 + k * 4, 0)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-3, 0), foot + Vector2(sin(_time * 6.0 + k), -tall), foot + Vector2(3, 0)]), Vfx.glow(Vfx.FIRE_YELLOW if k == 1 else Vfx.FIRE_ORANGE, 1.4))
