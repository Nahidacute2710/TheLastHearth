class_name EchoAltar
extends WorldProp
## Hồi Âm (D4, CELLAR_DESIGN.md §3): a place under the chimney where the tavern can be heard. Every
## three people Maren brought home who sit upstairs tonight make one Echo on each floor: stand and
## listen (E), and it gives all health and Warmth back. With nobody saved the regulars still talk up
## there, but there is not enough of them to warm her; the way down is open all the same.

signal heard

const PEOPLE_PER_ECHO: int = 3
const LISTEN_TIME: float = 1.4
const ART: String = "res://assets/environments/cellar/env_cellar_echo.png"
const KEY: String = "echo_%d_%d"
const VOICE_COLOR: Color = Color(1.0, 0.88, 0.62)

## Set by the area: which floor this one is on, so each floor has its own Echoes.
var floor_number: int = 1

var _left: float = 0.0
var _listener: Player = null
var _time: float = 0.0


func _init() -> void:
	body_size = Vector2(18, 8)
	prompt_key = &"PROMPT_LISTEN"


func _ready() -> void:
	super._ready()
	add_to_group(&"echo_altars")
	Vfx.make_emissive(self)
	LightPool.attach(self, Vector2(0, -18), 70.0, Vfx.FIRE_YELLOW, 0.6, func() -> bool: return echoes_left() > 0)


## Echoes each floor holds tonight.
static func echoes_per_floor() -> int:
	return WorkerDb.saved_count() / PEOPLE_PER_ECHO


func echoes_left() -> int:
	var used: int = 0
	for i: int in echoes_per_floor():
		if GameState.blessings.rested_altars.has(KEY % [floor_number, i]):
			used += 1
	return echoes_per_floor() - used


func is_listening() -> bool:
	return _left > 0.0


func _use(actor: Node2D) -> void:
	var maren: Player = actor as Player
	if maren == null or is_listening():
		return
	if echoes_left() <= 0:
		EventBus.toast_requested.emit(tr(&"TOAST_ECHO_NONE") if echoes_per_floor() == 0 else tr(&"TOAST_ECHO_QUIET"))
		return
	_listener = maren
	_left = LISTEN_TIME
	maren.hold_for_skill(LISTEN_TIME)
	EventBus.sfx_requested.emit(&"name_whisper")


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _left <= 0.0:
		return
	_left -= delta
	if _listener == null or not is_instance_valid(_listener) or _listener.is_dead():
		_left = 0.0
	elif _left <= 0.0:
		_hear()


func _hear() -> void:
	var number: int = echoes_per_floor() - echoes_left()
	GameState.blessings.rested_altars.append(KEY % [floor_number, number])
	_listener.release_skill_hold()
	_listener.get_health().heal(_listener.get_max_health())
	GameState.add_warmth(GameState.skills.warmth_max)
	EventBus.sfx_requested.emit(&"hearth_kindle")
	var people: Array[WorkerData] = WorkerDb.saved()
	var who: WorkerData = people[(number + floor_number * 5) % people.size()]
	WorldText.over(_listener, "%s: %s" % [tr(who.name_key), tr(StringName("ECHO_" + String(who.id).to_upper()))], VOICE_COLOR, 4.0)
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), _listener.global_position + Vector2(0, -14), Vector2.UP, 26, 90.0)
		Vfx.flash_light(get_parent(), _listener.global_position, Vfx.FIRE_YELLOW, 120.0, 1.2, 1.0)
	_listener = null
	heard.emit()


func _draw() -> void:
	var art: Texture2D = ArtStyle.texture(ART)
	if art != null:
		draw_texture(art, Vector2(-art.get_width() * 0.5, 5.0 - art.get_height()))
	else:
		draw_rect(Rect2(-8, -20, 16, 22), Color("6e4a3a"))
	var left: int = echoes_left()
	for i: int in left:
		draw_circle(Vector2((i - (left - 1) * 0.5) * 7.0, -44.0), 2.0, Vfx.glow(Vfx.FIRE_YELLOW, 1.3))
	if left <= 0:
		return
	for i: int in 3:                                    # sound coming down the flue
		var fall: float = fmod(_time * 0.35 + i / 3.0, 1.0)
		draw_arc(Vector2(0, -38.0 + fall * 20.0), 4.0 + fall * 6.0, PI * 0.15, PI * 0.85, 10, Color(Vfx.FIRE_CORE, 0.7 * sin(fall * PI)), 1.0)
	if is_listening():
		draw_arc(Vector2(0, -22), 24.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - _left / LISTEN_TIME), 28, Vfx.FIRE_YELLOW, 2.0)
