class_name SilentAltar
extends WorldProp
## The Whispers of the Flame altar of a floor (C4.2, docs/redesign/BLESSINGS.md §1). Cold on day 1
## ("something in it is still asleep"); from day 2 it burns and offers 3 whispers from the pool, one
## to keep for this run. Each altar once per run, at most RunModifiers.MAX_PER_RUN per run.
## (The class keeps its C2 name: the prop placement script and the floor scenes refer to it.)

const STONE: Color = Color(0.32, 0.3, 0.34)
const STONE_TOP: Color = Color(0.4, 0.38, 0.42)
const COLD_EMBER: Color = Color(0.5, 0.4, 0.35)
const FLAME: Color = Color(1.0, 0.6, 0.2)
const FLAME_CORE: Color = Color(1.0, 0.88, 0.5)

## D1: hearts given back by resting at the fire, once per altar and run 🧪. The doors of the new Mine
## shut behind her, so a floor needs one place to breathe.
const REST_HEAL: int = 2

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _time: float = 0.0


func _init() -> void:
	body_size = Vector2(20, 10)
	prompt_key = &"PROMPT_EXAMINE"


func _ready() -> void:
	super()
	_rng.randomize()
	EventBus.blessing_taken.connect(_on_blessing_changed.unbind(1))
	EventBus.blessings_cleared.connect(_on_blessing_changed)
	_on_blessing_changed()
	Vfx.make_emissive(self)
	LightPool.attach(self, Vector2(0, -20), 56.0, Vfx.FIRE_ORANGE, 0.6, is_lit)


func _process(delta: float) -> void:
	if is_lit():
		_time += delta
		queue_redraw()


## Burning (day 2 on) and not used this run.
func is_lit() -> bool:
	return GameState.day >= RunModifiers.FIRST_DAY and not is_used()


func is_used() -> bool:
	return GameState.blessings.used_altars.has(get_key())


## Can offer whispers now: lit, the run is not full and the pool has something new.
func can_offer() -> bool:
	if not is_lit() or GameState.blessings.is_full():
		return false
	for blessing: BlessingData in RunModifiers.pool():
		if not GameState.blessings.has(blessing.id):
			return true
	return false


## The fire still has warmth for her this run.
func can_rest() -> bool:
	return GameState.day >= RunModifiers.FIRST_DAY and not GameState.blessings.rested_altars.has(get_key())


func get_key() -> String:
	return String(get_path()) if is_inside_tree() else ""


func _use(actor: Node2D) -> void:
	_rest(actor as Player)
	if GameState.day < RunModifiers.FIRST_DAY:
		EventBus.toast_requested.emit(tr(&"TOAST_ALTAR_SILENT"))
	elif is_used():
		EventBus.toast_requested.emit(tr(&"TOAST_ALTAR_USED"))
	elif not can_offer():
		EventBus.toast_requested.emit(tr(&"TOAST_ALTAR_FULL"))
	else:
		EventBus.sfx_requested.emit(&"hearth_kindle")
		EventBus.blessing_altar_requested.emit(get_key(), GameState.blessings.draw(_rng))


func _rest(player: Player) -> void:
	if player == null or not can_rest() or player.get_health().current_health >= player.get_max_health():
		return
	GameState.blessings.rested_altars.append(get_key())
	player.get_health().heal(REST_HEAL)
	EventBus.toast_requested.emit(tr(&"TOAST_ALTAR_REST") % REST_HEAL)
	EventBus.sfx_requested.emit(&"warm_spread")
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position + Vector2(0, -20), Vector2.UP, 14, 60.0)


func _on_blessing_changed() -> void:
	if not is_inside_tree():
		return
	if interactable != null:
		interactable.prompt_key = &"PROMPT_ALTAR_PRAY" if is_lit() else &"PROMPT_EXAMINE"
	queue_redraw()


func _draw() -> void:
	var art: String = "lit" if is_lit() else "cold"
	if ArtStyle.draw(self, "res://assets/environments/world/env_whisper_altar_%s.png" % art, Vector2(-16, -42)):
		if is_lit():
			_draw_embers()
		return
	draw_rect(Rect2(-10, -16, 20, 16), STONE)
	draw_rect(Rect2(-6, -22, 12, 6), STONE_TOP)
	if not is_lit():
		draw_circle(Vector2(0, -24), 2.0, COLD_EMBER)
		return
	var flicker: float = 1.0 + 0.2 * sin(_time * 8.0)
	draw_circle(Vector2(0, -26), 4.5 * flicker, FLAME)
	draw_circle(Vector2(0, -25), 2.2 * flicker, FLAME_CORE)


## Sparks climbing from the cupped hands, so the altar reads as awake from across the room.
func _draw_embers() -> void:
	for i: int in 5:
		var rise: float = fmod(_time * 0.6 + i * 0.21, 1.0)
		var at: Vector2 = Vector2(sin(_time * 2.0 + i * 2.1) * 5.0, -30.0 - rise * 22.0).round()
		draw_rect(Rect2(at, Vector2.ONE), Color(Vfx.glow(Vfx.FIRE_YELLOW, 1.3), 1.0 - rise))
