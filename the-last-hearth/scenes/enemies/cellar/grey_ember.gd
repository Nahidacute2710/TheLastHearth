class_name GreyEmber
extends Enemy
## Grey Ember (D4): a spark that has eaten its own light and drinks everybody else's. It circles the
## lantern, drinks from it (Warmth runs out, the lamp dims: hit it to stop that), and darts at her in a
## straight line. A cold hearth bowl (ColdBowl) is stronger than it is: whatever darts, or is knocked,
## into one falls in, and the bowl burns again.

const DART_SPEED: float = 235.0
const DART_TIME: float = 0.42
const DRINK_REACH: float = 84.0
const DRINK_EVERY: float = 0.35
const DRINK_COST: int = 3

var _drink_left: float = 0.0


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"dart", 0.6, DART_TIME, 0.8).near(20.0, 110.0).lane(DART_SPEED * DART_TIME, 6.0).hurts(data.attack_damage, data.attack_knockback) \
				.weighs(2.4, 1.6, 2).aims(0.65).sounds(&"wisp_hiss").runs(_dart),
		EnemyMove.make(&"drink", 0.55, 1.8, 0.6).near(30.0, DRINK_REACH).weighs(1.4, 6.0, 1).quiet().sounds(&"wisp_puff").runs(_drink).finishes(queue_redraw) \
				.when(func(_read: MarenRead) -> float: return 1.0 if GameState.get_warmth() > 0 else 0.3),
		EnemyMove.make(&"puff", 0.7, 0.12, 0.7).near(0.0, 22.0).circle(24.0).hurts(1, 160.0).weighs(1.2, 3.0, 1).sounds(&"wisp_puff"),
	]


func art_action() -> StringName:
	return &"drink" if is_drinking() else &""


func is_drinking() -> bool:
	return state == State.ATTACK and moves.current != null and moves.current.id == &"drink"


## Rushing, or thrown back by a blow: a bowl can catch it.
func is_flying_loose() -> bool:
	return state == State.HURT or (state == State.ATTACK and moves.current != null and moves.current.id == &"dart")


func _dart(_delta: float) -> void:
	velocity = moves.aim * DART_SPEED
	moves.hit_touching(8.0)


func _drink(delta: float) -> void:
	velocity = Vector2.ZERO
	var maren: Player = target as Player
	if maren == null or maren.is_dead() or maren.global_position.distance_to(global_position) > DRINK_REACH * 1.3:
		moves.finish()
		return
	queue_redraw()
	SceneLight.drain(0.12)
	_drink_left -= delta
	if _drink_left <= 0.0:
		_drink_left = DRINK_EVERY
		GameState.spend_warmth(mini(GameState.get_warmth(), DRINK_COST))


## Into the bowl: gone at once, with what it carried.
func fall_in(at: Vector2) -> void:
	if is_dead():
		return
	global_position = at + Vector2(0, 2)
	reset_physics_interpolation()
	_health.take_damage(maxi(_health.current_health, 1))


## The light it draws out of the lantern.
func _draw() -> void:
	if not is_drinking() or target == null or not is_instance_valid(target):
		return
	var lamp: Vector2 = to_local(target.global_position) + SceneLight.LANTERN_OFFSET
	var mouth: Vector2 = Vector2(0, -16)
	for i: int in 9:
		var along: float = fposmod(_state_time * 1.6 + i / 9.0, 1.0)
		var at: Vector2 = lamp.lerp(mouth, along) + Vector2(0, -10.0 * sin(along * PI) + 3.0 * sin(i * 2.4 + _state_time * 8.0))
		draw_rect(Rect2(at.round(), Vector2(2, 2)), Vfx.FIRE_YELLOW.lerp(Vfx.ASH_LIGHT, along))
