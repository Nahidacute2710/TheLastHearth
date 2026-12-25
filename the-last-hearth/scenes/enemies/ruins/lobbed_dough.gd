class_name LobbedDough
extends LobbedRock
## D3: a lump of dough from Maeve the baker. It sticks to her boots; one dodge shakes it off.

const DOUGH: Color = Color("d9c7a0")


func _land() -> void:
	set_physics_process(false)
	EventBus.sfx_requested.emit(&"wisp_puff")
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var body: Node2D = node as Node2D
		if body == null or body.global_position.distance_to(global_position) > radius + 4.0:
			continue
		var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(body)
		if hurtbox != null and hurtbox.receive_hit(damage, Vector2.ZERO, self):
			SlowedSteps.on(body, 0.5, 2.6)
	GroundMark.spawn(get_parent(), global_position, GroundMark.Kind.RUBBLE, 8.0, 2.0)
	queue_free()


func _draw() -> void:
	var t: float = clampf(_age / flight, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius * lerpf(0.3, 1.0, t), Color(1.0, 0.3, 0.15, 0.18))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, RING, 1.0)
	var at: Vector2 = _from.lerp(Vector2.ZERO, t) + Vector2(0, -PEAK * sin(PI * t))
	draw_circle(at, 5.0, DOUGH.darkened(0.45))
	draw_circle(at + Vector2(-0.5, -0.5), 4.0, DOUGH)
