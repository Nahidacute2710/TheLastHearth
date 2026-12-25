class_name SlowedSteps
extends Node
## D3: Maren walks slowly for a while (ink on her boots, a lantern in her eyes). One at a time: a new
## one only makes the old one last. A dodge shakes it off when `shaken_off` is set.

const NODE_NAME: String = "SlowedSteps"

var factor: float = 0.6
var left: float = 0.0
var shaken_off: bool = true


static func on(body: Node2D, new_factor: float, seconds: float, dodge_ends_it: bool = true) -> SlowedSteps:
	var maren: Player = body as Player
	if maren == null:
		return null
	var steps: SlowedSteps = maren.get_node_or_null(NODE_NAME) as SlowedSteps
	if steps == null:
		steps = SlowedSteps.new()
		steps.name = NODE_NAME
		maren.add_child(steps)
	steps.factor = new_factor
	steps.left = maxf(steps.left, seconds)
	steps.shaken_off = dodge_ends_it
	return steps


func _physics_process(delta: float) -> void:
	var maren: Player = get_parent() as Player
	left -= delta
	if left <= 0.0 or maren == null or maren.is_dead() or (shaken_off and maren.time_since_dodge < delta * 2.0):
		queue_free()
		return
	maren.wade(factor)
