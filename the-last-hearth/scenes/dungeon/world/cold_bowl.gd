class_name ColdBowl
extends WorldProp
## A hearth bowl gone cold (D4, H1-03…H2-06). A grey ember that darts or is knocked into it falls in
## and the bowl burns again until Maren leaves the floor: light, and once a little health for whoever
## stands by it.

signal kindled

const CATCH: float = 15.0
const HEAL: int = 2
const REACH: float = 24.0
const ART: String = "res://assets/environments/cellar/env_cellar_bowl_%s.png"

var lit: bool = false
var spent: bool = false

var _time: float = 0.0


func _init() -> void:
	body_size = Vector2(16, 8)
	prompt_key = &"PROMPT_EXAMINE"


func _ready() -> void:
	super._ready()
	add_to_group(&"cold_bowls")
	Vfx.make_emissive(self)
	LightPool.attach(self, Vector2(0, -12), 88.0, Vfx.FIRE_ORANGE, 0.8, func() -> bool: return lit)


func _physics_process(delta: float) -> void:
	_time += delta
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var ember: GreyEmber = node as GreyEmber
		if ember != null and not ember.is_dead() and ember.is_flying_loose() and ember.global_position.distance_to(global_position) <= CATCH:
			ember.fall_in(global_position)
			kindle()
	if not lit:
		return
	queue_redraw()
	var maren: Player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if not spent and maren != null and not maren.is_dead() and maren.global_position.distance_to(global_position) <= REACH and maren.get_health().current_health < maren.get_max_health():
		spent = true
		maren.get_health().heal(HEAL)
		EventBus.sfx_requested.emit(&"warm_spread")


func kindle() -> void:
	EventBus.sfx_requested.emit(&"hearth_kindle")
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position + Vector2(0, -12), Vector2.UP, 16, 70.0)
	if lit:
		return
	lit = true
	GameState.add_warmth(10)
	kindled.emit()
	queue_redraw()


func _use(_actor: Node2D) -> void:
	WallReading.show_text(&"CELLAR_READ_BOWL_LIT" if lit else &"CELLAR_READ_BOWL")


func _draw() -> void:
	var art: Texture2D = ArtStyle.texture(ART % ("lit" if lit else "cold"))
	if art != null:
		draw_texture(art, Vector2(-art.get_width() * 0.5, 5.0 - art.get_height()))
	else:
		draw_rect(Rect2(-9, -8, 18, 10), Color("5f6670"))
		if lit:
			draw_circle(Vector2(0, -10), 5.0, Vfx.FIRE_ORANGE)
	if lit and not spent:
		for i: int in 3:
			var rise: float = fmod(_time * 0.7 + i * 0.33, 1.0)
			draw_rect(Rect2(Vector2(sin(_time * 2.0 + i * 2.0) * 5.0, -16.0 - rise * 18.0).round(), Vector2.ONE), Color(Vfx.glow(Vfx.FIRE_YELLOW, 1.3), 1.0 - rise))
