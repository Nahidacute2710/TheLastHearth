class_name RiteFurnace
extends StaticBody2D
## C6.4: one of the four stone furnaces of the rite (coal, leaf, sap, flame). The Celebrant lights it
## by reading for a while (`reading` 0..1). In phase 1 a lit one can be put out: two blows, or one
## Coal Blast. In phase 2 it is a friend: its round of light wipes Ash Marks (RiteArena).

signal doused

const HITS_TO_DOUSE: int = 2
## One hit this strong (Coal Blast) puts it out at once.
const BLAST_DAMAGE: int = 3
const LIGHT_RADIUS: float = 36.0
const ART: String = "res://assets/environments/ruins/env_ruins_furnace_%s.png"

var symbol: int = NamePillar.Symbol.COAL
var is_lit: bool = false
## Maren's blows only count while this is on (phase 1).
var can_douse: bool = true
var reading: float = 0.0
## The round of safe light is drawn (phase 2).
var shows_light: bool = false
var hits: int = 0

var _time: float = 0.0
var _hurtbox: HurtboxComponent = null


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	Vfx.make_emissive(self)
	var foot: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(26, 14)
	foot.shape = rect
	add_child(foot)
	_hurtbox = HurtboxComponent.new()
	_hurtbox.collision_layer = 16
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurtbox.hit_sfx = &"ore_hit"
	var body: CollisionShape2D = CollisionShape2D.new()
	var tall: RectangleShape2D = RectangleShape2D.new()
	tall.size = Vector2(28, 26)
	body.shape = tall
	body.position = Vector2(0, -8)
	_hurtbox.add_child(body)
	add_child(_hurtbox)
	_hurtbox.hurt.connect(_on_hurt)
	LightPool.attach(self, Vector2(0, -10), 90.0, Vfx.FIRE_ORANGE, 0.9, func() -> bool: return is_lit)
	ArtStyle.watch(self)


func get_hurtbox() -> HurtboxComponent:
	return _hurtbox


func light(on: bool) -> void:
	reading = 0.0
	hits = 0
	if is_lit == on:
		return
	is_lit = on
	EventBus.sfx_requested.emit(&"lantern_relight" if on else &"wisp_puff")
	if on:
		Vfx.flash_light(get_parent(), global_position, Vfx.FIRE_ORANGE, 90.0, 1.2, 0.4)
	else:
		CombatFx.ash_burst(get_parent(), global_position, 8.0)
	queue_redraw()


func _on_hurt(damage: int, _knockback: Vector2, _source: Node2D) -> void:
	if not is_lit or not can_douse:
		return
	hits += HITS_TO_DOUSE if damage >= BLAST_DAMAGE else 1
	if hits >= HITS_TO_DOUSE:
		light(false)
		doused.emit()


func _process(delta: float) -> void:
	_time += delta
	if is_lit or reading > 0.0:
		queue_redraw()


func _draw() -> void:
	if not ArtStyle.draw(self, ART % ("lit" if is_lit else "dark"), Vector2(-24, -30)):
		draw_rect(Rect2(-14, -22, 28, 28), Color(0.4, 0.4, 0.46))
		draw_rect(Rect2(-8, -12, 16, 12), Vfx.FIRE_ORANGE if is_lit else Color(0.1, 0.09, 0.12))
	NamePillar.draw_symbol(self, Vector2(0, -21), symbol, NamePillar.COLORS[symbol] if is_lit else Color(0.24, 0.26, 0.32))
	if is_lit:
		if shows_light:
			draw_circle(Vector2.ZERO, LIGHT_RADIUS, Color(Vfx.FIRE_YELLOW, 0.10))
			draw_arc(Vector2.ZERO, LIGHT_RADIUS + sin(_time * 3.0), 0.0, TAU, 40, Color(Vfx.FIRE_YELLOW, 0.8), 1.0)
		for k: int in 3:
			var height: float = 9.0 - k * 2.0 + 2.0 * sin(_time * 9.0 + k * 1.7)
			var foot: Vector2 = Vector2(-5 + k * 5, 0)
			draw_colored_polygon(PackedVector2Array([foot + Vector2(-3, 0), foot + Vector2(sin(_time * 7.0 + k), -height), foot + Vector2(3, 0)]), Vfx.glow(Vfx.FIRE_YELLOW if k == 1 else Vfx.FIRE_ORANGE, 1.5))
	elif reading > 0.0:
		draw_circle(Vector2(0, -4), 3.0 + reading * 6.0, Color(Vfx.FIRE_ORANGE, 0.3 + 0.5 * reading))
