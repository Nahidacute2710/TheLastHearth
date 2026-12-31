class_name CrackMeter
extends Node2D
## The crack in the ash that covers a creature (D1, COMBAT_V2.md §3). Child of an Enemy whose data
## has a crack_capacity. Blows fill it, it closes again when Maren stops pressing. Full = shattered:
## the creature stands still, takes more damage, and she can raise her lantern (E) to relight the
## person inside, or finish an animal off. Draws the bar, the cracks on the body and the E prompt.
## Bosses and mini-bosses show their bar on the BossBar instead. Values 🧪.

signal shattered
signal mended
## Crack added (Fire Chain shares it).
signal gained(amount: float)

const PER_DAMAGE: float = 6.0
const SNEAK_FACTOR: float = 2.0
const WEAK_FACTOR: float = 2.0
const DECAY_DELAY: float = 2.5
const DECAY: float = 10.0
const BOSS_DECAY: float = 6.0
const SHATTERED_DAMAGE: float = 1.5
## After being relit (or mending) a boss cannot crack for a while, and each time takes more.
const IMMUNE_TIME: float = 9.0
const GROWTH: float = 1.15
const PROMPT_RANGE: float = 64.0

const BAR_WIDTH: float = 20.0
const COLD: Color = Color(0.55, 0.85, 1.0)
const OWN_LIGHT: Color = Color(1.05, 1.15, 1.3)
const COLD_DARK: Color = Color(0.05, 0.08, 0.13, 0.85)
const WARY_COLOR: Color = Color(0.45, 1.0, 0.75)
const LABEL_FONT: Font = preload("res://resources/ui/fnt_hud.tres")
## Crack lines over the body, as points from the feet for a 36 px tall body.
static var _lines: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-1, -30), Vector2(2, -25), Vector2(-1, -21), Vector2(1, -16)]),
	PackedVector2Array([Vector2(1, -16), Vector2(5, -14), Vector2(6, -9)]),
	PackedVector2Array([Vector2(-1, -21), Vector2(-5, -18), Vector2(-6, -13), Vector2(-4, -9)]),
	PackedVector2Array([Vector2(1, -16), Vector2(-1, -11), Vector2(2, -6), Vector2(1, -2)]),
	PackedVector2Array([Vector2(2, -25), Vector2(6, -23), Vector2(7, -19)]),
]

var enemy: Enemy = null
var capacity: float = 60.0
var value: float = 0.0
## Tricks this creature remembers (HabitMemory): repeated ones crack less.
var habits: HabitMemory = HabitMemory.new()
var times_shattered: int = 0
## Lifts every crack gained (Fire Eye's "See the Cracks").
var gain_factor: float = 1.0
## Maren is relighting it now: no prompt.
var being_lit: bool = false

var _since_hit: float = INF
var _shattered: bool = false
var _immune_left: float = 0.0
var _time: float = 0.0
var _wary_flash: float = 0.0
var _boss: bool = false


func setup(of: Enemy) -> void:
	enemy = of
	name = "CrackMeter"
	capacity = of.data.crack_capacity
	_boss = of.data is BossData or of.data is MiniBossData
	z_as_relative = false
	z_index = Vfx.Z_WARNING
	Vfx.make_unshaded(self)


func is_shattered() -> bool:
	return _shattered


func ratio() -> float:
	return clampf(value / maxf(capacity, 1.0), 0.0, 1.0)


func can_crack() -> bool:
	return not _shattered and _immune_left <= 0.0 and enemy != null and not enemy.is_dead()


## Crack one blow is worth. `sneaked`: from behind, or while the creature was winding up.
func worth(damage: int, sneaked: bool, effects: HitEffects) -> float:
	var amount: float = PER_DAMAGE * damage
	if sneaked:
		amount *= SNEAK_FACTOR
	if effects != null:
		if effects.weapon_id != &"" and enemy.data.weak_to.has(effects.weapon_id):
			amount *= WEAK_FACTOR
		amount += effects.crack
		if enemy.has_active_armor() and not enemy.data.wooden:  # bark is no shell
			amount *= effects.armor_crack_factor
	return amount * gain_factor


func would_fill(amount: float) -> bool:
	return can_crack() and value + amount >= capacity


## Adds crack. `trick` (&"" = none) is remembered and worth less each time. True when it shattered.
func add(amount: float, trick: StringName = &"") -> bool:
	if trick != &"":
		if habits.is_wary(trick):
			_wary_flash = 0.6
		amount *= habits.record(trick)
	if amount <= 0.0 or not can_crack():
		return false
	value += amount
	_since_hit = 0.0
	gained.emit(amount)
	if _shattered:
		return true
	if value < capacity:
		_send()
		return false
	_shattered = true
	value = capacity
	times_shattered += 1
	_send()
	shattered.emit()
	return true


## Closes the crack (relit boss, or the time ran out). `immune`: no crack for a while.
func mend(immune: bool) -> void:
	_shattered = false
	being_lit = false
	value = 0.0
	if _boss:
		capacity *= GROWTH
	_immune_left = IMMUNE_TIME if immune else 0.5
	_send()
	mended.emit()


func _physics_process(delta: float) -> void:
	if enemy == null or enemy.is_dead():
		visible = false
		return
	habits.tick(delta)
	_time += delta
	_since_hit += delta
	_immune_left = maxf(_immune_left - delta, 0.0)
	_wary_flash = maxf(_wary_flash - delta, 0.0)
	if not _shattered and value > 0.0 and _since_hit >= DECAY_DELAY:
		value = maxf(value - (BOSS_DECAY if _boss else DECAY) * delta, 0.0)
		_send()
	queue_redraw()


## A cold ring round its eyes: it has seen this trick too often.
func show_wary() -> void:
	_wary_flash = 0.6


func _send() -> void:
	if _boss:
		EventBus.boss_crack_changed.emit(ratio(), _shattered)


func _draw() -> void:
	if enemy == null:
		return
	_draw_cracks()
	var top: float = -enemy.get_head_height()
	if not _boss and value > 0.0:
		var at: Vector2 = Vector2(-BAR_WIDTH * 0.5, top - 3.0)
		draw_rect(Rect2(at - Vector2.ONE, Vector2(BAR_WIDTH + 2.0, 4.0)), COLD_DARK)
		var fill: Color = COLD if not _shattered else Color(COLD.lightened(0.5 + 0.5 * sin(_time * 14.0)), 1.0)
		draw_rect(Rect2(at, Vector2(BAR_WIDTH * ratio(), 2.0)), fill)
	if _wary_flash > 0.0:
		draw_arc(Vector2(0, top + 6.0), 6.0 + 6.0 * (0.6 - _wary_flash), 0.0, TAU, 18, Color(WARY_COLOR, _wary_flash / 0.6), 2.0)
	if _shattered and not being_lit and enemy.can_be_relit():
		_draw_prompt(Vector2(0, top - 12.0))


func _draw_cracks() -> void:
	var part: float = ratio()
	if part < 0.2 or (_shattered and _light_own_picture()):
		return
	var tall: float = enemy.get_head_height() / 36.0
	var color: Color = COLD
	if _shattered:
		color = COLD.lightened(0.35 + 0.3 * sin(_time * 10.0))
	if Vfx.enabled():
		color = Vfx.glow(color, 1.5 if _shattered else 1.2)
	var shown: float = part * _lines.size()
	for i: int in _lines.size():
		var length: float = clampf(shown - i, 0.0, 1.0)
		if length <= 0.0:
			break
		var points: PackedVector2Array = _lines[i]
		var steps: int = maxi(1, roundi((points.size() - 1) * length))
		for s: int in steps:
			if _shattered:
				draw_line(points[s] * tall, points[s + 1] * tall, Color(color, 0.3), 3.0)
			draw_line(points[s] * tall, points[s + 1] * tall, Color(color, 0.95), 1.0)


## D7: a creature with a cracked picture of its own shows that one, lit from the inside so it reads in
## the dark. False: it has none, the lines are drawn over it.
func _light_own_picture() -> bool:
	var art: AnimatedSprite2D = EnemyRim.body_of(enemy) as AnimatedSprite2D
	if art == null or not String(art.animation).begins_with("cracked"):
		return false
	var picture: Texture2D = FigurePixels.frame_of(art)
	if picture == null:
		return false
	var size: Vector2 = picture.get_size()
	var corner: Vector2 = art.offset - (size * 0.5 if art.centered else Vector2.ZERO)
	draw_set_transform_matrix(global_transform.affine_inverse() * art.global_transform)
	draw_texture_rect(picture, Rect2(corner, Vector2(-size.x if art.flip_h else size.x, size.y)), false, Color(OWN_LIGHT, 0.72 + 0.2 * sin(_time * 7.0)))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	return true


## The key to press, once Maren is near enough to read it.
func _draw_prompt(at: Vector2) -> void:
	var who: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	if who == null or who.global_position.distance_to(enemy.global_position) > PROMPT_RANGE:
		return
	draw_key(self, at, _time, Color(1.0, 0.82, 0.45) if enemy.data.hollow else COLD)


## The `interact` key in a little box, bobbing (KneelMark draws it too).
static func draw_key(item: CanvasItem, at: Vector2, time: float, tint: Color) -> void:
	var key: String = InputGlyphs.short_label(&"interact")
	var width: float = LABEL_FONT.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10).x
	var bob: float = roundf(sin(time * 6.0))
	var box: Rect2 = Rect2(at + Vector2(-width * 0.5 - 4.0, -7.0 + bob), Vector2(width + 8.0, 13.0))
	item.draw_rect(box.grow(1.0), Color(0.08, 0.06, 0.08, 0.95))
	item.draw_rect(box, tint)
	item.draw_string(LABEL_FONT, box.position + Vector2(4.0, 10.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color(0.1, 0.07, 0.06))
