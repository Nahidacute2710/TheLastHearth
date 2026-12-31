class_name FolkPose
extends RefCounted
## D7: what somebody of the inn is doing right now, for the picture only. Written on the person's
## Sprite2D and read by its SpriteAnimator (which has no body to ask), so guests, residents and the
## placeholder look all go the same way.

const ACTION: StringName = &"folk_action"
const HEADING: StringName = &"folk_heading"

const STAND: StringName = &"idle"
const WALK: StringName = &"walk"
const SIT: StringName = &"sit"
const EAT: StringName = &"eat"
## Talking: seated, and on one's feet.
const CHAT: StringName = &"chat"
const TALK: StringName = &"talk"
const HABIT: StringName = &"habit"


static func put(sprite: Sprite2D, action: StringName, heading: Vector2 = Vector2.ZERO) -> void:
	sprite.set_meta(ACTION, action)
	sprite.set_meta(HEADING, heading)


static func of(sprite: Node) -> StringName:
	return sprite.get_meta(ACTION, STAND) as StringName


static func heading_of(sprite: Node) -> Vector2:
	return sprite.get_meta(HEADING, Vector2.ZERO) as Vector2
