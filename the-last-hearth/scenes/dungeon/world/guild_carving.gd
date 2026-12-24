class_name GuildCarving
extends WallReading
## C6.5 (RUINS_DESIGN.md §7.2): a stone with the old letters of the Hearthkeepers in the Mine and the
## Forest. Mắt Lửa makes them glow; only the awakened skill lets Maren read them. The first reading
## puts the page in the Memory Book (`flag_id`), later ones just read it again.

const LETTERS: Color = Color(1.0, 0.82, 0.35)


func _init() -> void:
	super._init()
	look = Look.WALL
	needs_fire_eye = true
	z_index = 0


func _ready() -> void:
	super._ready()
	z_index = AshFog.ABOVE_FOG_Z


func can_read() -> bool:
	return is_done() or (_revealed and GameState.is_skill_awakened(&"fire_eye"))


func get_text_key() -> StringName:
	if can_read():
		return StringName(String(text_key) + "_BODY")
	return &"GUILD_CARVING_DIM" if _revealed else &"GUILD_CARVING_HIDDEN"


func _use(_actor: Node2D) -> void:
	show_text(get_text_key())
	if can_read() and not is_done():
		EventBus.toast_requested.emit(tr(&"TOAST_STORY_FOUND") % tr(text_key))
		mark_done()
		GameState.world.set_flag(Unlocks.NEW_STORY)


func _draw() -> void:
	super._draw()
	if _revealed or is_done():
		for i: int in 3:
			draw_rect(Rect2(-6, -22 + i * 5, 12 - (i * 5) % 4, 2), Vfx.glow(LETTERS, 1.3))
