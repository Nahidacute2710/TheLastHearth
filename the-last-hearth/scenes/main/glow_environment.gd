class_name GlowEnvironment
extends WorldEnvironment
## VFX batch V1: 2D glow (needs rendering/viewport/hdr_2d). Only colours above 1.0 bloom: fire,
## coal, sparks, enemy eyes and fire skills are pushed over 1 with Vfx.glow / the emissive shader.
## On with "Đồ họa: Mới", off with "Tạm" or "Quầng sáng: Tắt" (for weak machines); weaker with reduced flashes. The UI layer is not touched
## (background_canvas_max_layer 0).

const INTENSITY: float = 0.8
const INTENSITY_REDUCED: float = 0.45
const THRESHOLD: float = 1.0
const LUMINANCE_CAP: float = 1.6
## Weight of each blur level 0..6 (small halo + a softer wide one) 🧪.
const GLOW_LEVELS: Array[float] = [0.0, 1.0, 0.7, 0.35, 0.0, 0.0, 0.0]

var _reduced: bool = false
var _on: bool = true


func _ready() -> void:
	name = "GlowEnvironment"
	process_mode = Node.PROCESS_MODE_ALWAYS  # changed from the settings while the game waits
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = 0
	env.glow_intensity = INTENSITY
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = THRESHOLD
	env.glow_hdr_scale = 2.0
	# A 3× white hit flash must not bloom into a fog ball: brightness over this is ignored.
	env.glow_hdr_luminance_cap = LUMINANCE_CAP
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for level: int in 7:
		env.set_glow_level(level, GLOW_LEVELS[level])
	environment = env
	_reduced = GameSettings.flashes_reduced
	_on = GameSettings.glow_on
	_apply()
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: _apply())


func is_glowing() -> bool:
	return environment.glow_enabled


func _process(_delta: float) -> void:
	if _reduced != GameSettings.flashes_reduced or _on != GameSettings.glow_on:
		_reduced = GameSettings.flashes_reduced
		_on = GameSettings.glow_on
		_apply()


func _apply() -> void:
	environment.glow_enabled = Vfx.enabled() and _on
	environment.glow_intensity = INTENSITY_REDUCED if _reduced else INTENSITY
	Vfx.set_emissive_energy(Vfx.EMISSIVE_ENERGY if Vfx.enabled() else 1.0)
