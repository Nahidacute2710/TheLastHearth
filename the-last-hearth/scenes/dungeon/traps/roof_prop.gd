class_name RoofProp
extends RoomTrap
## Timber holding up cracked rock: two blows (or a heavy one, a blast, a beetle) and the roof comes
## down on the ring after WARNING seconds. Cover until then.

const RADIUS: float = 40.0
const WARNING: float = 0.7
const ENEMY_DAMAGE: int = 3
const ENEMY_CRACK: float = 50.0
const ART: String = "res://assets/environments/mine/env_roof_prop.png"
## D2: a dead tree that comes down instead.
const TREE_ART: String = "res://assets/environments/forest/env_forest_dead_tree.png"

## D3: a cracked column, a bookcase that leans.
const RUINS_ART: Dictionary[StringName, String] = {
	&"column": "res://assets/environments/ruins/env_ruins_cracked_column.png",
	&"shelf": "res://assets/environments/ruins/env_ruins_leaning_shelf.png",
}

var hits_left: int = 2
var fallen: bool = false

var _fall_left: float = -1.0
var _body: StaticBody2D = null


func _setup() -> void:
	_add_hurtbox(8.0, Vector2(0, -10))
	_body = _add_body(5.0)


func nav_outline() -> PackedVector2Array:
	return _box_outline(Vector2(7, 6)) if hits_left > 0 else PackedVector2Array()


func _struck(power: int, _direction: Vector2, _by_maren: bool) -> void:
	if hits_left <= 0:
		return
	hits_left -= 2 if power >= 3 else 1
	EventBus.sfx_requested.emit(&"wood_chop")
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position + Vector2(0, -30), Vector2.DOWN, 6, 50.0)
	if hits_left <= 0:
		_give_way()
	queue_redraw()


func _give_way() -> void:
	_fall_left = WARNING
	_hurtbox.set_deferred(&"monitorable", false)
	EventBus.sfx_requested.emit(&"wood_break")
	var rock: FallingRock = FallingRock.new()
	rock.player = _maren()
	rock.radius = RADIUS
	rock.fuse = WARNING
	get_parent().add_child(rock)
	rock.global_position = global_position


func _tick(delta: float) -> void:
	if _fall_left < 0.0:
		return
	_fall_left -= delta
	queue_redraw()
	if _fall_left > 0.0:
		return
	_fall_left = -1.0
	fallen = true
	_body.queue_free()
	for enemy: Enemy in _enemies():
		if enemy.global_position.distance_to(global_position) <= RADIUS + enemy.get_body_radius():
			_hit_enemy(enemy, ENEMY_DAMAGE, ENEMY_CRACK, 60.0, 0.4)
	if Vfx.enabled():
		SkillFx.rocks(get_parent(), global_position, 14)
		SkillFx.smoke(get_parent(), global_position, RADIUS)
	EventBus.sfx_requested.emit(&"impact_heavy_low")


func _draw() -> void:
	if fallen and look == &"tree":
		for i: int in 5:
			var way: Vector2 = Vector2.from_angle(0.4 + i * 1.9) * Vector2(24, 12)
			draw_line(-way * 0.5, way, Color("20141a"), 6.0)
			draw_line(-way * 0.5 + Vector2(0, -1), way + Vector2(0, -1), Color("5a3626"), 3.0)
		return
	if fallen and look == &"shelf":
		var covers: Array[Color] = [Color("7a2f36"), Color("3d5a80"), Color("4f6b3a"), Color("5a3626"), Color("8a5a3c")]
		for i: int in 13:
			var spot: Vector2 = Vector2.from_angle(i * 2.4) * (3.0 + 2.2 * i) * Vector2(1.0, 0.55)
			draw_rect(Rect2(spot - Vector2(5, 3), Vector2(10, 5)), Color("20141a"))
			draw_rect(Rect2(spot - Vector2(4, 2), Vector2(8, 3)), covers[i % 5])
		return
	if fallen:
		for i: int in 7:
			var at: Vector2 = Vector2.from_angle(i * 2.4) * (4.0 + 3.0 * i)
			draw_circle(Vector2(at.x, at.y * 0.6), 4.0 - 0.3 * i, Color("3b3440"))
			draw_circle(Vector2(at.x - 1, at.y * 0.6 - 1), 2.4 - 0.2 * i, Color("6a6170"))
		return
	draw_circle(Vector2(0, 1), 8.0, Color(0, 0, 0, 0.35))
	var lean: float = 0.0
	if _fall_left >= 0.0:
		lean = 0.35 * (1.0 - _fall_left / WARNING)
	elif hits_left == 1:
		lean = 0.06
	draw_set_transform(Vector2.ZERO, lean)
	var art: Texture2D = ArtStyle.texture(TREE_ART if look == &"tree" else RUINS_ART.get(look, ART))
	if art != null:
		draw_texture(art, Vector2(-art.get_width() * 0.5, 2.0 - art.get_height()))
	else:
		draw_rect(Rect2(-3, -38, 6, 40), Color("6e4a30"))
		draw_rect(Rect2(-3, -38, 2, 40), Color("94663f"))
		draw_rect(Rect2(-14, -42, 28, 6), Color("5b3b26"))
		draw_rect(Rect2(-14, -42, 28, 2), Color("94663f"))
	if hits_left == 1:
		draw_line(Vector2(-3, -18), Vector2(3, -13), Color("20141a"), 1.0)
		draw_line(Vector2(3, -20), Vector2(-1, -14), Color("20141a"), 1.0)
	draw_set_transform(Vector2.ZERO)
