class_name OreCartRun
extends Node2D
## A loaded cart let go down the rails across the boss room (D1). The lane lights up, then it comes:
## too heavy to guard (violet). It runs over whoever is on the rails, the Foreman included.

signal ran_over(enemy: Enemy)

const ART: String = "res://assets/environments/mine/env_mine_cart.png"
const WARN: float = 1.15
const SPEED: float = 330.0
const HALF: float = 13.0
const DAMAGE: int = 2
const ENEMY_DAMAGE: int = 6
const ENEMY_CRACK: float = 45.0

var arena: Rect2 = Rect2()
var y: float = 0.0
var from_left: bool = true

var _age: float = 0.0
var _x: float = 0.0
var _met: Array[int] = []


static func send(parent: Node, room: Rect2, lane: float, left: bool) -> OreCartRun:
	var cart: OreCartRun = OreCartRun.new()
	cart.arena = room
	cart.y = lane
	cart.from_left = left
	parent.add_child(cart)
	cart.global_position = Vector2(0.0, lane)
	return cart


func _ready() -> void:
	add_to_group(&"danger_spots")
	_x = arena.position.x - 14.0 if from_left else arena.end.x + 14.0
	EventBus.sfx_requested.emit(&"boss_charge_windup")


func _physics_process(delta: float) -> void:
	_age += delta / Difficulty.warning_factor()
	queue_redraw()
	if _age < WARN:
		return
	var way: float = 1.0 if from_left else -1.0
	_x += SPEED * delta * way
	if int(_age * 60.0) % 3 == 0:
		SkillFx.sparks(get_parent(), Vector2(_x, y + 3.0), Vector2(-way, -0.4), 2, 60.0)
	for group: StringName in [Player.GROUP, MemoryShade.GROUP, &"enemies"]:
		for node: Node in get_tree().get_nodes_in_group(group):
			_meet(node as Node2D, way)
	if _x < arena.position.x - 20.0 or _x > arena.end.x + 20.0:
		queue_free()


func _meet(body: Node2D, way: float) -> void:
	if body == null or _met.has(body.get_instance_id()):
		return
	var wide: float = (body as Enemy).get_body_radius() if body is Enemy else 5.0
	if absf(body.global_position.x - _x) > 16.0 or absf(body.global_position.y - y) > HALF + wide:
		return
	_met.append(body.get_instance_id())
	var hurtbox: HurtboxComponent = MoveRunner.hurtbox_of(body)
	if hurtbox == null:
		return
	var push: Vector2 = Vector2(way * 200.0, 120.0 * signf(body.global_position.y - y + 0.01))
	var effects: HitEffects = HitEffects.new()
	if body is Enemy:
		if (body as Enemy).data is BossData:
			ran_over.emit(body as Enemy)
			return
		effects.crack = ENEMY_CRACK
		CombatArea.hit(hurtbox, ENEMY_DAMAGE, Vector2(_x, y), 240.0, self, effects)
		return
	effects.unblockable = true
	hurtbox.receive_hit(DAMAGE, push, self, effects)


func _draw() -> void:
	var warn: float = clampf(_age / WARN, 0.0, 1.0)
	if _age < WARN:
		var lane: Rect2 = Rect2(arena.position.x, -HALF, arena.size.x, HALF * 2.0)
		draw_rect(lane, Color(MoveTelegraph.VIOLET, 0.12 + 0.2 * warn))
		draw_rect(lane, Color(MoveTelegraph.VIOLET, 0.85), false, 1.0)
		WarningPattern.rect(self, lane, true)
		var filled: float = arena.size.x * warn
		draw_rect(Rect2(arena.position.x if from_left else arena.end.x - filled, -HALF, filled, HALF * 2.0), Color(MoveTelegraph.VIOLET, 0.14))
		return
	var art: Texture2D = ArtStyle.texture(ART)
	draw_circle(Vector2(_x, 5.0), 13.0, Color(0, 0, 0, 0.35))
	if art != null:
		draw_texture(art, Vector2(_x - art.get_width() * 0.5, 10.0 - art.get_height() + sin(_age * 60.0)))
	else:
		draw_rect(Rect2(_x - 14.0, -16.0, 28.0, 22.0), Color(0.4, 0.3, 0.25))
