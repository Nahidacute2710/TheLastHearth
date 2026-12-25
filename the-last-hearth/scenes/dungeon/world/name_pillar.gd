class_name NamePillar
extends StaticBody2D
## A stone pillar of the rite (C6): one of the four symbols (coal, leaf, sap, flame) and its own note.
## Maren strikes it to answer. Used by the counting rhyme of the Temple and by phase 3 of the Hollow
## Celebrant, so the puzzle teaches the boss (RUINS_DESIGN.md §4.1, §5.4).
## A real light always comes with its note; `glow(false)` is the feint (dim, silent).

signal struck(symbol: int)

enum Symbol { COAL, LEAF, SAP, FLAME }

const COUNT: int = 4
const NAMES: PackedStringArray = ["coal", "leaf", "sap", "flame"]
const COLORS: Array[Color] = [Color(0.72, 0.8, 0.95), Color(0.62, 0.86, 0.48), Color(0.97, 0.72, 0.29), Color(1.0, 0.5, 0.2)]
const HIT_HEIGHT: float = 14.0

var symbol: int = Symbol.COAL
## Small number over the pillar (1–4), 0 = none. Shown only while hints are on (Settings).
var number: int = 0
## Lights on by itself until cleared (a right answer).
var held: bool = false
## Waits for her answer (boss phase 3): pale outline, symbol readable.
var waiting: bool = false

var _glow_left: float = 0.0
var _dim: bool = false
var _hurtbox: HurtboxComponent = null


static func create(which: int) -> NamePillar:
	var pillar: NamePillar = NamePillar.new()
	pillar.symbol = which
	pillar.name = "Pillar_%s" % NAMES[which]
	return pillar


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	Vfx.make_emissive(self)
	var foot: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(16, 10)
	foot.shape = rect
	add_child(foot)
	_hurtbox = HurtboxComponent.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = 16
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurtbox.hit_sfx = &"ore_hit"
	var body: CollisionShape2D = CollisionShape2D.new()
	var tall: RectangleShape2D = RectangleShape2D.new()
	tall.size = Vector2(20, 26)
	body.shape = tall
	body.position = Vector2(0, -HIT_HEIGHT * 0.5)
	_hurtbox.add_child(body)
	add_child(_hurtbox)
	_hurtbox.hurt.connect(func(_damage: int, _knockback: Vector2, _source: Node2D) -> void: struck.emit(symbol))
	ArtStyle.watch(self)


func get_hurtbox() -> HurtboxComponent:
	return _hurtbox


static func note_of(which: int) -> StringName:
	return StringName("rite_note_%s" % NAMES[which])


## Shines for `seconds`. Real = bright with its note; a feint is dim and silent.
func glow(seconds: float, real: bool = true) -> void:
	_glow_left = seconds
	_dim = not real
	if real:
		EventBus.sfx_requested.emit(note_of(symbol))
		if Vfx.enabled():
			Vfx.flash_light(get_parent(), global_position + Vector2(0, -18), COLORS[symbol], 56.0, 1.0, seconds)
	queue_redraw()


func hold(on: bool) -> void:
	held = on
	if on:
		EventBus.sfx_requested.emit(note_of(symbol))
	queue_redraw()


func clear() -> void:
	held = false
	waiting = false
	number = 0
	_glow_left = 0.0
	queue_redraw()


func is_glowing() -> bool:
	return held or _glow_left > 0.0


func _process(delta: float) -> void:
	if _glow_left > 0.0:
		_glow_left = maxf(_glow_left - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	var on: bool = is_glowing()
	if not ArtStyle.draw(self, "res://assets/environments/ruins/env_ruins_pillar.png", Vector2(-16, -44)):
		draw_rect(Rect2(-9, -34, 18, 38), Color(0.45, 0.46, 0.52))
	var tint: Color = COLORS[symbol] if on and not _dim else (COLORS[symbol].lerp(Color(0.3, 0.32, 0.38), 0.6) if on else Color(0.24, 0.26, 0.32))
	if waiting and not on:
		tint = COLORS[symbol].lerp(Color(0.3, 0.32, 0.38), 0.35)
		draw_rect(Rect2(-10, -37, 20, 40), Color(1.0, 0.95, 0.8, 0.8), false, 1.0)
	draw_symbol(self, Vector2(0, -24), symbol, tint)
	if on and not _dim:
		if GameSettings.flashes_reduced:
			draw_rect(Rect2(-11, -38, 22, 42), COLORS[symbol], false, 3.0)
		else:
			draw_circle(Vector2(0, -24), 14.0, Color(COLORS[symbol], 0.25))
			draw_rect(Rect2(-10, -37, 20, 40), COLORS[symbol], false, 1.0)
	if number > 0 and SaveManager.settings.show_hints:
		var font: Font = WorldText.THEME.default_font
		draw_string_outline(font, Vector2(-8, -46), str(number), HORIZONTAL_ALIGNMENT_CENTER, 16, 10, 3, Color(0.08, 0.07, 0.1))
		draw_string(font, Vector2(-8, -46), str(number), HORIZONTAL_ALIGNMENT_CENTER, 16, 10, Color(1.0, 0.95, 0.8))


## The four symbols as shapes (told apart without colour).
static func draw_symbol(item: CanvasItem, at: Vector2, which: int, tint: Color) -> void:
	match which:
		Symbol.COAL:
			item.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 2), at + Vector2(-3, -4), at + Vector2(3, -5), at + Vector2(6, 0), at + Vector2(2, 5), at + Vector2(-3, 5)]), tint)
		Symbol.LEAF:
			item.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(4, -1), at + Vector2(0, 5), at + Vector2(-4, -1)]), tint)
			item.draw_line(at + Vector2(0, 4), at + Vector2(0, 8), tint, 1.0)
		Symbol.SAP:
			item.draw_circle(at + Vector2(0, 2), 4.0, tint)
			item.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(3, 0), at + Vector2(-3, 0)]), tint)
		_:
			item.draw_colored_polygon(PackedVector2Array([at + Vector2(-1, -8), at + Vector2(5, 0), at + Vector2(3, 5), at + Vector2(-3, 5), at + Vector2(-5, 0), at + Vector2(-2, -2)]), tint)
