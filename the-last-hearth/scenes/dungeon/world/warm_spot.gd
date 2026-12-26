class_name WarmSpot
extends Node2D
## D4: fire that still remembers people, in a room where a long fight happens (V1-12, V2-12, the
## Cellar). Standing by it for a moment gives Maren some health back, once in every phase of the
## fight, so a hurt player has a place to go and something to weigh: leave the boss alone, or bleed.
## Embers in a ring on the floor show that it has something left.

const GROUP: StringName = &"warm_spots"
const REACH: float = 26.0
const TIME: float = 1.0
const HEAL: int = 2
const BRAZIER: String = "res://assets/environments/ruins/env_ruins_brazier.png"
const EMBERS: int = 10

## &"brazier" draws a fire bowl, &"" nothing (the painted room shows the fire).
@export var look: StringName = &"brazier"
@export var heal: int = HEAL

var spent: bool = false

var _left: float = TIME
var _time: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	Vfx.make_unshaded(self)
	if look != &"":
		LightPool.attach(self, Vector2(0, -8), 60.0, Vfx.FIRE_ORANGE, 0.7, func() -> bool: return not spent)
	if look == &"brazier":
		var bowl: Sprite2D = Sprite2D.new()
		bowl.name = "Bowl"
		bowl.texture = load(BRAZIER) as Texture2D
		bowl.offset = Vector2(0, -bowl.texture.get_height() * 0.5 + 3.0)
		add_child(bowl)


## A new phase of the fight: it has warmth to give again. Called by the boss.
static func renew_all(tree: SceneTree) -> void:
	for node: Node in tree.get_nodes_in_group(GROUP):
		(node as WarmSpot).renew()


func renew() -> void:
	if spent:
		spent = false
		EventBus.sfx_requested.emit(&"fuse_burn")
	_left = TIME


func is_near(who: Node2D) -> bool:
	return who.global_position.distance_to(global_position) <= REACH


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if spent:
		return
	var maren: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if maren == null or not is_near(maren) or maren.is_dead() or maren.get_health().current_health >= maren.get_max_health():
		_left = TIME
		return
	_left -= delta
	if _left <= 0.0:
		_left = TIME
		spent = true
		maren.get_health().heal(heal)
		EventBus.sfx_requested.emit(&"hearth_kindle")
		if Vfx.enabled():
			SkillFx.sparks(get_parent(), maren.global_position, Vector2.UP, 10, 50.0)


func _draw() -> void:
	if spent:
		return
	var share: float = 1.0 - _left / TIME
	for i: int in EMBERS:
		var angle: float = TAU * i / EMBERS + _time * 0.25
		var at: Vector2 = Vector2(cos(angle), sin(angle) * 0.6) * REACH
		var filled: bool = float(i) / EMBERS < share
		var glow: float = 0.55 + 0.35 * sin(_time * 3.0 + i * 1.7)
		draw_rect(Rect2(at.round() - Vector2.ONE, Vector2(2, 2)), Color(Vfx.FIRE_YELLOW if filled else Vfx.FIRE_ORANGE, 1.0 if filled else glow))
