class_name DigRow
extends Node2D
## The day shift, still digging (D1, COMBAT_V2.md §5.3): shadows of miners in one line cross the room
## from wall to wall and stop for nothing. The lanes they will take light up first; the dark lane
## is the gap. Each hurts Maren once (a guard holds it).

const FRAMES: String = "res://assets/enemies/hollow_miner/enm_hollow_miner_v2_frames.tres"
const WARN: float = 1.6
const SPACING: float = 32.0
const GAP: int = 2
const REACH: float = 13.0
const TINT: Color = Color(0.55, 0.8, 1.15, 0.8)

var arena: Rect2 = Rect2()
var from_left: bool = true
var speed: float = 66.0
## Lane heights (global) that have a digger, and the free ones.
var lanes: Array[float] = []
var free_lanes: Array[float] = []

var _age: float = 0.0
var _x: float = 0.0
var _hit: bool = false


static func send(parent: Node, room: Rect2, left: bool) -> DigRow:
	var row: DigRow = DigRow.new()
	row.arena = room
	row.from_left = left
	parent.add_child(row)
	row.global_position = Vector2.ZERO
	return row


func _ready() -> void:
	z_index = 1
	add_to_group(&"danger_spots")
	var count: int = maxi(int(arena.size.y / SPACING), 3)
	var gap: int = randi_range(0, count - GAP)
	for i: int in count:
		var y: float = arena.position.y + (i + 0.6) * arena.size.y / count
		if i >= gap and i < gap + GAP:
			free_lanes.append(y)
		else:
			lanes.append(y)
	_x = arena.position.x if from_left else arena.end.x


func is_moving() -> bool:
	return _age >= WARN


## How far `at` is from being walked over (px, bots): only the lanes, only what the line has yet to cross.
func gap_to(at: Vector2) -> float:
	var ahead: float = (at.x - _x) * (1.0 if from_left else -1.0)
	if ahead < -REACH or ahead > 100.0:
		return INF
	var gap: float = INF
	for y: float in lanes:
		gap = minf(gap, absf(at.y - y) - REACH)
	return gap


func way_out(at: Vector2) -> Vector2:
	var best: float = INF
	for y: float in free_lanes:
		if absf(y - at.y) < absf(best - at.y):
			best = y
	return Vector2(0.0, best - at.y) if best != INF else Vector2.ZERO


func _physics_process(delta: float) -> void:
	_age += delta / Difficulty.warning_factor()
	queue_redraw()
	if not is_moving():
		return
	_x += speed * delta * (1.0 if from_left else -1.0)
	if _x < arena.position.x - 8.0 or _x > arena.end.x + 8.0:
		queue_free()
		return
	var maren: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if _hit or maren == null:
		return
	for y: float in lanes:
		if absf(maren.global_position.x - _x) <= REACH and absf(maren.global_position.y - y) <= REACH:
			_hit = maren.get_hurtbox().receive_hit(1, Vector2(150.0 if from_left else -150.0, 0.0), _blow_at(y))
			return


## The blow comes from the digger, not from the corner this node stands in.
func _blow_at(y: float) -> Node2D:
	var spot: Marker2D = Marker2D.new()
	add_child(spot)
	spot.global_position = Vector2(_x - (12.0 if from_left else -12.0), y)
	get_tree().create_timer(0.5, false).timeout.connect(spot.queue_free)
	return spot


func _draw() -> void:
	var way: float = 1.0 if from_left else -1.0
	var far: float = arena.end.x if from_left else arena.position.x
	var warn: float = clampf(_age / WARN, 0.0, 1.0)
	var frames: SpriteFrames = ArtStyle.sprite_frames(FRAMES)
	for y: float in lanes:
		var start: float = _x
		draw_rect(Rect2(minf(start, far), y - 9.0, absf(far - start), 18.0), Color(MoveTelegraph.RED, 0.16 * warn))
		WarningPattern.rect(self, Rect2(minf(start, far), y - 9.0, absf(far - start), 18.0))
		for k: int in 3:
			var tip: float = start + way * (22.0 + k * 9.0 + fposmod(_age * 40.0, 9.0))
			draw_line(Vector2(tip - way * 4.0, y - 4.0), Vector2(tip, y), Color(MoveTelegraph.RED, 0.8 * warn), 1.0)
			draw_line(Vector2(tip - way * 4.0, y + 4.0), Vector2(tip, y), Color(MoveTelegraph.RED, 0.8 * warn), 1.0)
		if frames == null:
			draw_rect(Rect2(_x - 5.0, y - 20.0, 10.0, 22.0), TINT)
			continue
		var clip: StringName = &"attack_side" if is_moving() else &"windup_side"
		var count: int = frames.get_frame_count(clip)
		var tex: Texture2D = frames.get_frame_texture(clip, int(_age * 9.0 + y) % count)
		draw_set_transform(Vector2(_x, y), 0.0, Vector2(way, 1.0))
		draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height() + 4.0), Color(TINT, TINT.a * (0.35 + 0.65 * warn)))
		draw_set_transform(Vector2.ZERO)
