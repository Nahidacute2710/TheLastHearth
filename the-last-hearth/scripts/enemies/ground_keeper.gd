class_name GroundKeeper
extends Node
## D5: keeps a boss out of solid things (pillars, trees, walls), whatever moved it there: a dance, a
## hook, a landing, a scripted walk. Its own node, so that a boss that skips its usual frame (kneeling,
## roaring, at somebody's side) is still kept on open floor.

var _who: Enemy = null
var _body: CollisionShape2D = null
var _radius: float = 6.0


static func watch(who: Enemy, body: CollisionShape2D, radius: float) -> void:
	var keeper: GroundKeeper = GroundKeeper.new()
	keeper.name = "GroundKeeper"
	keeper._who = who
	keeper._body = body
	keeper._radius = radius
	who.add_child(keeper)


func _physics_process(_delta: float) -> void:
	if not _who.is_dead():
		FreeSpot.slide_out(_who, _body, _radius)
