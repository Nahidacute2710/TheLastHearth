class_name MarenRead
extends RefCounted
## What an enemy can see Maren doing (D1): moves are chosen by it, not in a fixed order. Any other
## target (a shade, a test dummy) reads as someone who just stands there.

const JUST_DODGED: float = 0.7

var distance: float = 0.0
## Unit vector from the enemy to her.
var toward: Vector2 = Vector2.RIGHT
## Seconds her guard has been up.
var guarding: float = 0.0
var just_dodged: bool = false
var eating: bool = false
var swinging: bool = false
## Angle between the enemy's facing and her (0 = in front, 180 = behind).
var side: float = 0.0
var hurt: bool = false


static func of(enemy: Enemy) -> MarenRead:
	var read: MarenRead = MarenRead.new()
	var target: Node2D = enemy.target
	if target == null or not is_instance_valid(target):
		return read
	var offset: Vector2 = target.global_position - enemy.global_position
	read.distance = offset.length()
	read.toward = offset.normalized() if offset != Vector2.ZERO else Vector2.RIGHT
	read.side = absf(rad_to_deg(enemy.get_facing().angle_to(offset))) if offset != Vector2.ZERO else 0.0
	var maren: Player = target as Player
	if maren == null:
		return read
	read.guarding = maren.get_guard().held_time if maren.get_guard().is_up() else 0.0
	read.just_dodged = maren.time_since_dodge < JUST_DODGED
	read.eating = maren.get_lunch().is_eating()
	read.swinging = maren.get_attack().is_swinging()
	read.hurt = maren.get_health().current_health <= 2
	return read
