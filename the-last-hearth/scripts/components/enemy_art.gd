class_name EnemyArt
extends RefCounted
## D7: which picture an Enemy shows now, by reading it only. The art names its own gestures: the
## SpriteFrames carry the table "moves" (move id -> gesture, written by tools/pixel_art/draw_acting.py),
## so each move has its own "windup_<gesture>" and "attack_<gesture>". A figure without that table, or
## without one of the newer actions, keeps what it had.

const MOVES: StringName = &"moves"
## Newer pictures that take the place of an older action when the art has them.
const BETTER: Dictionary = {&"idle": &"breathe", &"walk": &"stride", &"hurt": &"reel"}
## A blow that carries the body this fast (px/s) after its picture has ended runs instead of sliding.
const RUNNING: float = 45.0
## The walk cycle is drawn for the creature's own speed; its feet keep up with any other.
const SLOWEST_STEP: float = 0.55
const FASTEST_STEP: float = 2.2


## Actions to look for, most wanted first. `asked`: the creature named `action` itself (digging,
## chewing, drinking...). `ran_out`: the picture of this blow has ended and the blow goes on.
static func wishes(enemy: Enemy, frames: SpriteFrames, action: StringName, asked: bool, ran_out: bool) -> Array[StringName]:
	var out: Array[StringName] = []
	if asked:
		out.append(action)
		return out
	match enemy.state:
		Enemy.State.WINDUP:
			var gesture: StringName = gesture_of(enemy, frames)
			if gesture != &"":
				out.append(StringName("windup_%s" % gesture))
		Enemy.State.ATTACK:
			if ran_out and enemy.velocity.length() > RUNNING:
				out.append_array([&"charge", &"stride", &"walk"])
			var gesture: StringName = gesture_of(enemy, frames)
			if gesture != &"":
				out.append(StringName("attack_%s" % gesture))
		Enemy.State.RECOVER:
			if action == &"idle":
				out.append(&"recover")
		Enemy.State.STUNNED:
			if enemy.is_shattered():
				out.append(&"cracked")
	if BETTER.has(action):
		out.append(BETTER[action])
	out.append(action)
	return out


static func gesture_of(enemy: Enemy, frames: SpriteFrames) -> StringName:
	if enemy.moves == null or enemy.moves.current == null or not frames.has_meta(MOVES):
		return &""
	return (frames.get_meta(MOVES) as Dictionary).get(enemy.moves.current.id, &"")


## What the creature's own art_action() asks for, unless its art has a gesture for that move. A loop it
## asks for during the blow (a charge) stays: the gesture is only the moment of the hit.
static func own_action(enemy: Enemy, frames: SpriteFrames, asked: StringName) -> StringName:
	if asked == &"" or asked == &"idle" or not enemy.state in [Enemy.State.WINDUP, Enemy.State.ATTACK]:
		return asked
	if enemy.state == Enemy.State.ATTACK:
		for name: StringName in [asked, StringName("%s_side" % asked)]:
			if frames.has_animation(name) and frames.get_animation_loop(name):
				return asked
	return &"" if gesture_of(enemy, frames) != &"" else asked


static func step_speed(enemy: Enemy) -> float:
	var usual: float = enemy.data.move_speed if enemy.data != null else 0.0
	return clampf(enemy.velocity.length() / usual, SLOWEST_STEP, FASTEST_STEP) if usual > 1.0 else 1.0


## The pictures of the fire coming back, for FreedSoul (empty when the art has none).
static func relit_pictures(enemy: Enemy) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	var art: SpriteAnimator = null
	for node: Node in enemy.find_children("*", "SpriteAnimator", true, false):
		if (node as SpriteAnimator).visible and (node as SpriteAnimator).sprite_frames != null:
			art = node as SpriteAnimator
			break
	if art == null:
		return out
	var anim: StringName = &"relit"
	if not art.sprite_frames.has_animation(anim):
		var parts: PackedStringArray = String(art.animation).split("_")
		var dir: String = parts[parts.size() - 1]
		anim = StringName("relit_%s" % (dir if dir in ["down", "up", "side"] else "down"))
	if art.sprite_frames.has_animation(anim):
		for i: int in art.sprite_frames.get_frame_count(anim):
			out.append(art.sprite_frames.get_frame_texture(anim, i))
	return out
