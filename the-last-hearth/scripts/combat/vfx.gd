class_name Vfx
extends RefCounted
## VFX batch (owner 2026-12-23): shared rules for the "wow" effects. Visual only: no effect here
## touches damage, hitboxes, attack timing or the logic hit-stop.
## - Colours come from the 32-colour palette (ART_BIBLE 10.2); glowing parts multiply a palette
##   colour by an HDR `energy` (> 1 lets WorldEnvironment glow pick it up), never a new hue.
## - Draw order keeps attack reads on top: ground marks < bodies < effects < red warning zones
##   (Z_WARNING) < the real-attack glint (AttackGlint, z 6).
## - Every spawn checks a budget (particle nodes, lights) so a crowded fight keeps 60 FPS.
## - New effects show only with "Đồ họa: Mới" (ArtStyle.use_new); "Tạm" keeps the P1 effects.

## Cracks, scorch marks and dust lying on the floor: under bodies and under warning zones.
const Z_GROUND: int = -1
## Particles, trails, flashes and lights: above bodies and the ash fog.
const Z_FX: int = 4
## Red warning zones (GroundMarker, falling-rock rings): above every effect, below the glint.
const Z_WARNING: int = 5

const GROUP_PARTICLES: StringName = &"vfx_particles"
const GROUP_LIGHTS: StringName = &"vfx_lights"
const GROUP_MARKS: StringName = &"vfx_marks"
## Live particle emitters at once (each up to ~24 particles). Values 🧪.
const MAX_PARTICLE_NODES: int = 40
const MAX_LIGHTS: int = 10
const MAX_MARKS: int = 24
## Each light already shining dims a new flash by this share (see flash_light).
const LIGHT_CROWD_DIM: float = 0.35

## Palette (ART_BIBLE 10.2), by name.
const FIRE_CORE: Color = Color("ffe9a8")
const FIRE_YELLOW: Color = Color("f7b54a")
const FIRE_ORANGE: Color = Color("e07b2e")
const EMBER_RED: Color = Color("a9432a")
const ASH_WHITE: Color = Color("e3e1da")
const ASH_LIGHT: Color = Color("c9c6c0")
const STONE_LIGHT: Color = Color("9aa3ad")
const ASH: Color = Color("8e8c8a")
const SLATE: Color = Color("5f6670")
const STONE_COLD: Color = Color("3e4452")
const SHADOW_PURPLE: Color = Color("2e2838")
const ASH_BLACK: Color = Color("16141c")
const WINE: Color = Color("7a2e35")
const METAL: Color = Color("b9c2c9")
const DANGER: Color = Color("c23b3b")
const HUSH_MAGIC: Color = Color("8fb8d9")
const HUSH_BRIGHT: Color = Color("cfe6f2")
const GOLD: Color = Color("ffd35c")
const MEMORY: Color = Color("fff4d6")
## Phong cách v2 (#33–#36): cold Hollow body and its glow (eyes, cracks, flaking ash).
const HOLLOW_LIGHT: Color = Color("7c8794")
const HOLLOW_MID: Color = Color("4f5866")
const HOLLOW_GLOW: Color = Color("8fe8ff")
const HOLLOW_GLOW_DEEP: Color = Color("3f9fd6")

## HDR multiplier of fire-coloured pixels under the emissive shader (eyes, flames, coal) 🧪.
const EMISSIVE_ENERGY: float = 1.8
const EMISSIVE_SHADER: Shader = preload("res://resources/shaders/emissive.gdshader")

static var _slow_token: int = 0
## Speed the game runs at when nothing is slowed (the bot watch mode changes it).
static var base_speed: float = 1.0
static var _light_texture: Texture2D = null
static var _emissive: ShaderMaterial = null
static var _emissive_base: float = EMISSIVE_ENERGY
static var _emissive_boost: float = 1.0
static var _unshaded: CanvasItemMaterial = null
static var _dot_texture: Texture2D = null


## True when the new effects are on ("Đồ họa: Mới").
static func enabled() -> bool:
	return ArtStyle.use_new


## Slow motion for `seconds` of real time (boss death, phase change), then normal speed again.
## Only for moments where the fight pauses anyway (a boss dying or roaring, invulnerable).
## VFX V8: the two extra layers under a very heavy hit (a low thump + a high crack), on top of
## the hit's own sound. Same hits as the optional screen shake. "Mới" only.
static func heavy_hit_sound() -> void:
	if not enabled():
		return
	EventBus.sfx_requested.emit(&"impact_heavy_low")
	EventBus.sfx_requested.emit(&"impact_heavy_high")


static func slow_motion(seconds: float, scale: float) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or not enabled():
		return
	_slow_token += 1
	var token: int = _slow_token
	Engine.time_scale = clampf(scale, 0.05, 1.0) * base_speed
	await tree.create_timer(seconds, true, false, true).timeout
	if token == _slow_token:
		Engine.time_scale = base_speed


static func is_slow_motion() -> bool:
	return Engine.time_scale < base_speed


## One shared material: fire-coloured pixels of the item glow (energy 1 with "Tạm" = no change).
static func emissive_material() -> ShaderMaterial:
	if _emissive == null:
		_emissive = ShaderMaterial.new()
		_emissive.shader = EMISSIVE_SHADER
		_emissive.set_shader_parameter(&"energy", EMISSIVE_ENERGY if enabled() else 1.0)
	return _emissive


static func set_emissive_energy(energy: float) -> void:
	_emissive_base = energy
	emissive_material().set_shader_parameter(&"energy", _emissive_base * _emissive_boost)


## Phong cách v2: SceneLight darkens the dungeon; glowing pixels are pushed up by the same factor
## so eyes, flames and cracks still read as lights.
static func set_emissive_boost(boost: float) -> void:
	_emissive_boost = boost
	emissive_material().set_shader_parameter(&"energy", _emissive_base * _emissive_boost)


## Phong cách v2: warnings and readouts ignore the dungeon darkness (SceneLight), so attack reads
## never get worse in the dark. Keeps a material the item already has.
## Phong cách v2 "tăng liều hiệu ứng": skill and blast effects grow (2–4× a character), lights
## reach at least 96 px, trails thicken, smoke lingers. 1.0 with v1 / Tạm 🧪.
const DOSE_V2: float = 1.8
const LIGHT_MIN_V2: float = 96.0


static func dose() -> float:
	return DOSE_V2 if ArtStyle.is_v2() else 1.0


static func emissive_boost() -> float:
	return _emissive_boost


static func make_unshaded(item: CanvasItem) -> void:
	if item != null and item.material == null:
		item.material = unshaded_material()


static func unshaded_material() -> CanvasItemMaterial:
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _unshaded


## Makes the fire-coloured pixels of `item` glow (keeps a material it already has).
static func make_emissive(item: CanvasItem) -> void:
	if item != null and item.material == null:
		item.material = emissive_material()


## A palette colour made to glow: rgb × energy (HDR), alpha kept.
static func glow(color: Color, energy: float) -> Color:
	return Color(color.r * energy, color.g * energy, color.b * energy, color.a)


## True while `group` has fewer than `cap` live nodes.
static func room_for(group: StringName, cap: int) -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return tree != null and tree.get_node_count_in_group(group) < cap


## A one-shot particle burst at `at` (global) that frees itself; null when over budget or the
## parent is gone. The caller sets direction, speed, colours; `amount` is halved with reduced flashes.
static func burst(parent: Node, at: Vector2, amount: int, lifetime: float) -> CPUParticles2D:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	if not room_for(GROUP_PARTICLES, MAX_PARTICLE_NODES):
		return null
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.add_to_group(GROUP_PARTICLES)
	particles.z_index = Z_FX
	particles.z_as_relative = false
	particles.one_shot = true
	particles.emitting = false
	# Phong cách v2: fire, sparks and ash give light, the dungeon darkness must not dim them.
	particles.material = unshaded_material()
	particles.explosiveness = 1.0
	particles.amount = maxi(amount / 2, 2) if GameSettings.flashes_reduced else maxi(amount, 1)
	particles.lifetime = lifetime
	particles.gravity = Vector2.ZERO
	particles.local_coords = false
	particles.finished.connect(particles.queue_free)
	parent.add_child(particles)
	particles.global_position = at
	return particles


## Starts a burst made by `burst` (after its settings).
static func fire(particles: CPUParticles2D) -> void:
	if particles != null:
		particles.restart()
		particles.emitting = true


## Fade-out gradient for particle colour ramps: `from` → transparent.
static func fade_ramp(from: Color, to: Color = Color(0, 0, 0, 0)) -> Gradient:
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, from)
	ramp.set_color(1, Color(to.r, to.g, to.b, 0.0) if to.a == 0.0 else to)
	return ramp


## A short point light at `at` that fades out and frees itself (hit flash, spark, explosion).
## Null when over budget. Reduced flashes: half the energy.
static func flash_light(parent: Node, at: Vector2, color: Color, radius: float, energy: float, time: float) -> PointLight2D:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	if not room_for(GROUP_LIGHTS, MAX_LIGHTS):
		return null
	var light: PointLight2D = PointLight2D.new()
	light.add_to_group(GROUP_LIGHTS)
	light.texture = light_texture()
	if ArtStyle.is_v2():
		radius = maxf(radius * 1.5, LIGHT_MIN_V2)
	light.texture_scale = radius / 32.0
	light.color = color
	# Many hits in the same instant (a blast in a pack) share the brightness instead of whiting out.
	var crowd: int = (Engine.get_main_loop() as SceneTree).get_node_count_in_group(GROUP_LIGHTS)
	light.energy = energy * (0.5 if GameSettings.flashes_reduced else 1.0) / (1.0 + LIGHT_CROWD_DIM * crowd)
	light.blend_mode = Light2D.BLEND_MODE_ADD
	parent.add_child(light)
	light.global_position = at
	var tween: Tween = light.create_tween()
	tween.tween_property(light, "energy", 0.0, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(light.queue_free)
	return light


## A light that stays on `owner_node` (a burning torch, a warm ring) until it is freed. Not
## counted in the flash budget; null with "Tạm".
static func steady_light(owner_node: Node2D, offset: Vector2, color: Color, radius: float, energy: float) -> PointLight2D:
	if not enabled() or owner_node == null:
		return null
	var light: PointLight2D = PointLight2D.new()
	light.add_to_group(&"vfx_steady_lights")
	light.texture = light_texture()
	light.texture_scale = radius / 32.0
	light.color = color
	light.energy = energy * (0.5 if GameSettings.flashes_reduced else 1.0)
	light.position = offset
	owner_node.add_child(light)
	return light


## 64 px soft radial light (white centre to clear edge).
static func light_texture() -> Texture2D:
	if _light_texture == null:
		var gradient: Gradient = Gradient.new()
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.45, Color(1, 1, 1, 0.45))
		var texture: GradientTexture2D = GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		_light_texture = texture
	return _light_texture


## 2×2 white square for particles that should read as pixels, not blurry dots.
static func dot_texture() -> Texture2D:
	if _dot_texture == null:
		var image: Image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_dot_texture = ImageTexture.create_from_image(image)
	return _dot_texture
