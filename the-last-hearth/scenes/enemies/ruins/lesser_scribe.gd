class_name LesserScribe
extends Enemy
## Lesser Scribe (C6, D3 moves): writes from far off and backs away when she comes close, but slowly.
## a letter of ash under her feet · ink flicked from the quill (slows her boots) · strikes a line
## through the floor · writes a paper shield for somebody else.
## It is all paper: fire makes it drop everything for a moment.

const INK_REACH: float = 60.0
const INK_SLOW: float = 0.62
const INK_TIME: float = 1.6
const LINE_LENGTH: float = 176.0
const WARD_REACH: float = 150.0
const FIRE_FRIGHT: float = 0.9

@export var glyph_radius: float = 24.0
@export var glyph_delay: float = 1.0

var glyphs_written: int = 0

var _was_burning: bool = false


func _ready() -> void:
	super._ready()
	moves.stand_at = data.keep_distance


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"letter", data.windup_time, 0.05, data.attack_recover_time).near(30.0, 200.0).weighs(3.0).sounds(&"thrower_aim").strikes(_write),
		EnemyMove.make(&"ink", 0.55, 0.1, 0.9).near(0.0, INK_REACH - 4.0).arc(INK_REACH, 24.0).hurts(data.attack_damage, 90.0).weighs(2.4, 1.5).strikes(_flick),
		EnemyMove.make(&"strike_out", 0.95, 0.12, 1.3).near(56.0, 168.0).lane(LINE_LENGTH, 7.0).hurts(data.attack_damage, 120.0).weighs(1.5, 5.0, 1).aims(0.6).strikes(_strike_out),
		EnemyMove.make(&"ward", 0.8, 0.05, 0.9).near(40.0, 220.0).weighs(2.0, 8.0, 1).blind().quiet() \
				.when(func(_read: MarenRead) -> float: return 1.0 if _friend_to_shield() != null else 0.0).strikes(_write_ward),
	]


func _physics_process(delta: float) -> void:
	var burning: bool = burn.is_burning()
	if burning and not _was_burning and not is_dead() and not is_shattered():
		stun(FIRE_FRIGHT, true)
	_was_burning = burning
	super._physics_process(delta)


## The letter appears under Maren where she is NOW (it aims at her, not where she was).
func _write() -> void:
	if target == null or not is_instance_valid(target):
		return
	glyphs_written += 1
	var glyph: AshGlyph = AshGlyph.new()
	glyph.radius = glyph_radius
	glyph.delay = glyph_delay
	glyph.damage = data.attack_damage
	glyph.player = target
	var spot: Vector2 = _free_letter_spot()
	get_parent().add_child(glyph)
	glyph.global_position = spot
	EventBus.sfx_requested.emit(&"name_whisper")


func _flick() -> void:
	EventBus.sfx_requested.emit(&"wisp_spit")
	for victim: Node2D in moves.victims():
		if moves.current != null and moves.current.covers(victim.global_position - global_position, moves.aim) and moves.strike(victim, moves.current.damage, moves.current.knockback):
			SlowedSteps.on(victim, INK_SLOW, INK_TIME)
	for i: int in 5:
		InkSplash.spill(get_parent(), global_position + moves.aim.rotated((i - 2) * 0.18) * (22.0 + 8.0 * i))


func _strike_out() -> void:
	moves.land_shape()
	EventBus.sfx_requested.emit(&"swing_heavy")
	InkSplash.line(get_parent(), global_position, global_position + moves.aim * LINE_LENGTH)


func _write_ward() -> void:
	var friend: Enemy = _friend_to_shield()
	if friend != null:
		PaperWard.write_on(friend)
		EventBus.sfx_requested.emit(&"name_whisper")


func _friend_to_shield() -> Enemy:
	var best: Enemy = null
	for ally: Enemy in AttackDirector.allies_of(self, WARD_REACH):
		if ally.is_big() or PaperWard.is_on(ally) or ally is LesserScribe or ally.is_dead() or ally.state == State.IDLE:
			continue
		if best == null or ally.data.max_health > best.data.max_health:
			best = ally
	return best


## Several scribes do not write on top of each other: a taken spot moves the letter one step round.
func _free_letter_spot() -> Vector2:
	var spot: Vector2 = target.global_position
	for i: int in 6:
		var taken: bool = false
		for node: Node in get_tree().get_nodes_in_group(&"ash_glyphs"):
			var other: AshGlyph = node as AshGlyph
			if other != null and not other.has_burst \
					and other.global_position.distance_to(spot) < glyph_radius:
				taken = true
		if not taken:
			return spot
		spot = target.global_position + Vector2.from_angle(TAU * float(i) / 6.0) * glyph_radius * 1.3
	return spot
