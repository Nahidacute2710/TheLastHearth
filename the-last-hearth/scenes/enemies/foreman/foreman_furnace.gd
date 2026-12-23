class_name ForemanFurnace
extends StaticBody2D
## C3.2: the Old Coal Furnace behind the Hollow Foreman (redesign/BOSSES.md §2.2). Blocks like a
## wall. While the boss loads it (`start_loading`), hits count: `hits_needed` normal hits, or one
## armor-breaking hit (Armor Break, hammer charge 2+), put it out (`smashed`). Phase 2 drags it to
## the wall (`push_to_wall`, cannot be hit any more); phase 3 breaks it (`break_apart`).
## C3 playtest: a 3-notch fuel bar over it fills by one per Coal Carrier that reaches it
## (`add_fuel`); full = the boss comes to load it. While loading it blinks orange; put out, it
## bursts in sparks and the bar empties.
## Drawn in code (placeholder): a dark box that glows as it loads, with a ring clock above.

signal smashed

const SIZE: Vector2 = Vector2(30.0, 18.0)
const ART_PATH: String = "res://assets/environments/mine/env_foreman_furnace_%s.png"
const HURT_GROW: float = 4.0
const BODY_COLOR: Color = Color(0.22, 0.2, 0.22)
const GLOW_COLOR: Color = Color(1.0, 0.45, 0.1)
const SMOKE_COLOR: Color = Color(0.1, 0.1, 0.1, 0.8)
const SMOKE_TIME: float = 1.5
const BURST_TIME: float = 0.7
const BLINK: float = 0.15
const NOTCH_SIZE: Vector2 = Vector2(7.0, 4.0)
const NOTCH_GAP: float = 2.0
const NOTCH_EMPTY: Color = Color(0.12, 0.1, 0.1, 0.9)
const NOTCH_EDGE: Color = Color(1.0, 0.85, 0.6)

var hits_needed: int = 3
var loading: bool = false
var smashable: bool = true
var broken: bool = false
## Hits counted in the current loading (tests).
var hits: int = 0
## Coal delivered since it last loaded (0..fuel_max).
var fuel: int = 0
var fuel_max: int = 3

var _load_time: float = 1.0
var _load_left: float = 0.0
var _strong_hit: bool = false
var _smoke_left: float = 0.0
var _burst_left: float = 0.0
var _blink_time: float = 0.0
var _art_time: float = 0.0
var _hurtbox: HurtboxComponent = null


func _ready() -> void:
	ArtStyle.watch(self)
	Vfx.make_emissive(self)
	LightPool.attach(self, Vector2(0, -10), 60.0, Vfx.FIRE_ORANGE, 0.7, func() -> bool: return not broken)
	collision_layer = 1
	collision_mask = 0
	var body: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = SIZE
	body.shape = rect
	body.position = Vector2(0.0, -SIZE.y * 0.5)
	add_child(body)
	_hurtbox = HurtboxComponent.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = 16
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurtbox.hit_sfx = &"furnace_hit"
	var hurt_shape: CollisionShape2D = CollisionShape2D.new()
	var hurt_rect: RectangleShape2D = RectangleShape2D.new()
	hurt_rect.size = SIZE + Vector2(HURT_GROW, HURT_GROW) * 2.0
	hurt_shape.shape = hurt_rect
	hurt_shape.position = body.position
	_hurtbox.add_child(hurt_shape)
	add_child(_hurtbox)
	_hurtbox.effects_received.connect(_on_effects_received)
	_hurtbox.hurt.connect(_on_hurt)


func get_hurtbox() -> HurtboxComponent:
	return _hurtbox


## Where the boss stands to load it (in front, toward the room).
func front() -> Vector2:
	return global_position + Vector2(0.0, -SIZE.y - 14.0)


## One sack of coal tipped in. Returns true when that filled the bar.
func add_fuel() -> bool:
	fuel = mini(fuel + 1, fuel_max)
	queue_redraw()
	return is_full()


func is_full() -> bool:
	return fuel >= fuel_max


func clear_fuel() -> void:
	fuel = 0
	queue_redraw()


func start_loading(seconds: float) -> void:
	if not smashable:
		return
	loading = true
	hits = 0
	_load_time = maxf(seconds, 0.1)
	_load_left = _load_time
	queue_redraw()


## Loading ended: put out (smoke) or loaded.
func stop_loading(put_out: bool) -> void:
	loading = false
	_load_left = 0.0
	if put_out:
		_smoke_left = SMOKE_TIME
		_burst_left = BURST_TIME
	queue_redraw()


## Sparks flying after a smash (tests).
func is_bursting() -> bool:
	return _burst_left > 0.0


## 0..1 through the current loading.
func load_progress() -> float:
	return 1.0 - _load_left / _load_time if loading else 0.0


func push_to_wall(at: Vector2) -> void:
	stop_loading(false)
	smashable = false
	global_position = at
	queue_redraw()


func break_apart() -> void:
	stop_loading(false)
	smashable = false
	broken = true
	queue_redraw()


func _process(delta: float) -> void:
	# Only the drawn art animates (its flame); the placeholder stays still as before.
	if ArtStyle.use_new and not broken:
		_art_time += delta
		queue_redraw()


func _physics_process(delta: float) -> void:
	if loading:
		_load_left = maxf(_load_left - delta, 0.0)
		_blink_time += delta
		queue_redraw()
	if _smoke_left > 0.0 or _burst_left > 0.0:
		_smoke_left = maxf(_smoke_left - delta, 0.0)
		_burst_left = maxf(_burst_left - delta, 0.0)
		queue_redraw()


func _on_effects_received(effects: HitEffects, _source: Node2D) -> void:
	_strong_hit = effects != null and effects.armor_break > 0.0


func _on_hurt(_damage: int, _knockback: Vector2, _source: Node2D) -> void:
	var strong: bool = _strong_hit
	_strong_hit = false
	if not loading or not smashable:
		return
	hits += hits_needed if strong else 1
	queue_redraw()
	if hits >= hits_needed:
		smashed.emit()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2(-SIZE.x * 0.5, -SIZE.y), SIZE)
	if broken and ArtStyle.draw(self, ART_PATH % "broken", Vector2(-24, -32)):
		return
	if broken:
		for i: int in 4:
			draw_rect(Rect2(rect.position + Vector2(i * 7.0, 8.0 + (i % 2) * 4.0), Vector2(6, 5)), BODY_COLOR)
		return
	var lit: bool = loading and (GameSettings.flashes_reduced or int(_blink_time / BLINK) % 2 == 0)
	if ArtStyle.draw(self, ART_PATH % ("hot" if lit else "normal"), Vector2(-24, -32)):
		# Animated fire inside the mouth (rows 5-15 of the flame frame fill it).
		var flame: Texture2D = ArtStyle.texture(ArtStyle.FIRE_ART % (int(_art_time * ArtStyle.FIRE_FPS) % 4))
		if flame != null:
			draw_texture_rect_region(flame, Rect2(-8, -16, 16, 11), Rect2(0, 5, 16, 11))
	else:
		draw_rect(rect, Color(1.0, 0.55, 0.15) if lit else BODY_COLOR)
	if loading:
		draw_rect(rect.grow(2.0), GLOW_COLOR, false, 1.0)
	var glow: float = 0.25 + 0.75 * load_progress() if smashable else 0.15
	draw_rect(Rect2(rect.position + Vector2(8, 6), Vector2(SIZE.x - 16, 8)), Color(GLOW_COLOR, glow))
	if loading:
		var center: Vector2 = Vector2(0.0, -SIZE.y - 8.0)
		draw_arc(center, 5.0, -PI * 0.5, -PI * 0.5 + TAU * load_progress(), 16, GLOW_COLOR, 2.0)
		draw_string(ThemeDB.fallback_font, center + Vector2(-2, 3), str(hits), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	if smashable:
		_draw_fuel_bar()
	if _burst_left > 0.0:
		var t: float = 1.0 - _burst_left / BURST_TIME
		for i: int in 10:
			var angle: float = TAU * i / 10.0 + 0.3
			var spark: Vector2 = Vector2(0.0, -SIZE.y * 0.5) + Vector2.from_angle(angle) * (6.0 + 30.0 * t)
			draw_rect(Rect2(spark - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1.0, 0.8 - 0.5 * t, 0.2, 1.0 - t))
		draw_arc(Vector2(0.0, -SIZE.y * 0.5), 8.0 + 26.0 * t, 0.0, TAU, 24, Color(1.0, 1.0, 0.8, 1.0 - t), 2.0)
	if _smoke_left > 0.0:
		draw_circle(Vector2(0.0, -SIZE.y - 6.0 - (SMOKE_TIME - _smoke_left) * 8.0), 7.0, SMOKE_COLOR)


func _draw_fuel_bar() -> void:
	var width: float = fuel_max * NOTCH_SIZE.x + (fuel_max - 1) * NOTCH_GAP
	var y: float = -SIZE.y - 22.0 if loading else -SIZE.y - 9.0
	for i: int in fuel_max:
		var notch: Rect2 = Rect2(Vector2(-width * 0.5 + i * (NOTCH_SIZE.x + NOTCH_GAP), y), NOTCH_SIZE)
		draw_rect(notch, GLOW_COLOR if i < fuel else NOTCH_EMPTY)
		draw_rect(notch, NOTCH_EDGE, false, 1.0)
