class_name LobbedEmber
extends LobbedRock
## D3: something small and burning thrown high over cover (a candle, a shovel of coals, a drop of
## lamp oil). Hurts where it lands and leaves a little fire that lights whatever burns.

var burn_radius: float = 13.0
var burn_time: float = 1.6


static func throw_at(who: Enemy, from: Vector2, to: Vector2, wide: float, seconds: float, burns: float = 1.6) -> LobbedEmber:
	var ember: LobbedEmber = LobbedEmber.new()
	ember.thrower = who
	ember.damage = who.data.attack_damage
	ember.radius = wide
	ember.burn_radius = wide * 0.8
	ember.burn_time = burns
	ember.flight = seconds
	who.get_parent().add_child(ember)
	ember.launch(from, to)
	return ember


func _land() -> void:
	set_physics_process(false)
	EventBus.sfx_requested.emit(&"wisp_puff")
	for group: StringName in [Player.GROUP, MemoryShade.GROUP]:
		for node: Node in get_tree().get_nodes_in_group(group):
			var body: Node2D = node as Node2D
			if body == null or body.global_position.distance_to(global_position) > radius + 4.0:
				continue
			var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(body)
			if hurtbox != null:
				hurtbox.receive_hit(damage, global_position.direction_to(body.global_position) * 80.0, self)
	if burn_time > 0.0:
		var maren: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
		RiteFire.light(get_parent(), global_position, burn_radius, burn_time, 1, maren)
	Reactions.touch_with_fire(get_tree(), global_position, radius)
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position, Vector2.UP, 6, 55.0)
	queue_free()


func _draw() -> void:
	var t: float = clampf(_age / flight, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius * lerpf(0.3, 1.0, t), Color(1.0, 0.3, 0.15, 0.2))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, RING, 1.0)
	var at: Vector2 = _from.lerp(Vector2.ZERO, t) + Vector2(0, -PEAK * sin(PI * t))
	draw_circle(at, 4.0, Vfx.glow(Vfx.EMBER_RED, 1.3))
	draw_circle(at, 2.6, Vfx.glow(Vfx.FIRE_ORANGE, 1.6))
	draw_circle(at + Vector2(0, -1), 1.3, Vfx.glow(Vfx.FIRE_CORE, 1.8))
