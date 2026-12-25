class_name StreetLamp
extends Lantern
## D3: a street lamp of the Vael Ruins: lit by hand for free, it burns for the rest of the visit.
## Drifting Lanterns near it forget Maren and come to hang on its arm (DriftLantern).

const LIT_LAMP: Texture2D = preload("res://assets/environments/ruins/env_ruins_street_lamp_lit.png")
const DARK_LAMP: Texture2D = preload("res://assets/environments/ruins/env_ruins_street_lamp_dark.png")
const HEAD: Vector2 = Vector2(0, -50)
const HOOKS: Array[Vector2] = [Vector2(12, -40), Vector2(-12, -40), Vector2(15, -30), Vector2(-15, -30)]
const FRAME: Color = Color("33201a")

## Lanterns that came home to it.
var hanging: int = 0

var _time: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group(DriftLantern.LAMP_GROUP)
	LightPool.attach(self, HEAD, 96.0, Vfx.FIRE_YELLOW, 0.7, func() -> bool: return is_lit)


func hold_lantern() -> void:
	hanging = mini(hanging + 1, HOOKS.size())
	if Vfx.enabled():
		SkillFx.sparks(get_parent(), global_position + HEAD, Vector2.UP, 8, 60.0)
	queue_redraw()


func _process(delta: float) -> void:
	if hanging > 0:
		_time += delta
		queue_redraw()


func _on_interacted(_actor: Node2D) -> void:
	if light(true):
		EventBus.toast_requested.emit(tr(&"TOAST_STREET_LAMP_LIT"))


func _refresh() -> void:
	super._refresh()
	if ArtStyle.use_new:
		_sprite.texture = LIT_LAMP if is_lit else DARK_LAMP


## The arm and the small lanterns swinging from it.
func _draw() -> void:
	for i: int in hanging:
		var hook: Vector2 = HOOKS[i]
		var swing: float = sin(_time * 1.6 + i * 1.3) * 1.5
		draw_line(Vector2(0, hook.y - 5), hook + Vector2(0, -5), FRAME, 1.0)
		var at: Vector2 = (hook + Vector2(swing, 0)).round()
		draw_line(hook + Vector2(0, -5), at, FRAME, 1.0)
		draw_rect(Rect2(at + Vector2(-3, 0), Vector2(6, 7)), FRAME)
		draw_rect(Rect2(at + Vector2(-2, 1), Vector2(4, 5)), Vfx.FIRE_YELLOW)
		draw_rect(Rect2(at + Vector2(-1, 2), Vector2(2, 3)), Vfx.FIRE_CORE)
