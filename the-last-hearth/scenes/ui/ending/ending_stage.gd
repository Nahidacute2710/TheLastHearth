class_name EndingStage
extends Control
## D4: the stage the end of the story is played on: a painted room, a few figures, two or three lines,
## and silence. Fills the screen and pauses the world. A tap goes to the next line; holding Esc or E
## leaves the scene (EndingScenes writes the scenes, Ending keeps how far they have come).
##
## Runs by itself from Ending.step() on: when the fire was shared out (EventBus.ending_requested) and
## when a save is loaded in the middle of it. Each scene that is over is saved, in the tavern, so
## quitting loses nothing.

signal finished
## Never sent: whoever waits for it is left behind (a scene broken off by stop()).
signal _never

const BAR: float = 34.0
const HOLD_TIME: float = 0.9
const LINE_LEAST: float = 1.9
const LINE_PER_LETTER: float = 0.055
const TAP_AFTER: float = 0.25
const HINT_TIME: float = 3.0
const FIGURE_OFFSET: Vector2 = Vector2(0, -20)
const VOICE: Color = Color(1.0, 0.9, 0.72)
const SKIP_ACTIONS: Array[StringName] = [&"pause", &"ui_cancel", &"interact"]
const NEXT_ACTIONS: Array[StringName] = [&"interact", &"attack", &"ui_accept"]

## True while the present scene is being left: every wait returns at once.
var skipping: bool = false
var world: Node2D = null
var figures: Node2D = null

var _backdrop: Sprite2D = null
var _front: Sprite2D = null
var _glow: Node2D = null
var _veil: ColorRect = null
var _bars: Array[ColorRect] = []
var _speaker: Label = null
var _line: Label = null
var _hint: Label = null
var _center: Vector2 = Vector2.ZERO
var _zoom: float = 1.0
var _held: float = 0.0
var _hint_left: float = 0.0
var _next: bool = false
var _time: float = 0.0
var _delta: float = 0.0
var _playing: bool = false
## Goes up with every play() and stop(): a scene from before never moves on, its figures are gone.
var _run: int = 0
## Goes up with every new view: only the latest drift moves the camera.
var _view: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	_build()
	hide()
	EventBus.ending_requested.connect(play)


func _build() -> void:
	var night: ColorRect = _rect(self, Color("0b090d"))
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	world = Node2D.new()
	add_child(world)
	_backdrop = _picture()
	figures = Node2D.new()
	figures.y_sort_enabled = true
	world.add_child(figures)
	_front = _picture()
	_glow = Node2D.new()
	add_child(_glow)
	_veil = _rect(self, Color("0b090d"))
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	for preset: Control.LayoutPreset in [Control.PRESET_TOP_WIDE, Control.PRESET_BOTTOM_WIDE]:
		var bar: ColorRect = _rect(self, Color("0b090d"))
		bar.set_anchors_and_offsets_preset(preset)
		_bars.append(bar)
	_bars[0].offset_bottom = BAR
	_bars[1].offset_top = -BAR * 1.7
	_speaker = _label(Color(1.0, 0.72, 0.38))
	_speaker.offset_top = -BAR * 1.7 + 2.0
	_line = _label(VOICE)
	_line.offset_top = -BAR * 1.7 + 17.0
	_hint = _label(Color(0.72, 0.68, 0.66))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 9.0
	_hint.modulate.a = 0.0


func _rect(parent: Node, color: Color) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _picture() -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.centered = false
	world.add_child(sprite)
	return sprite


func _label(color: Color) -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.modulate = color
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_left = 40.0
	label.offset_right = -40.0
	return label


# --- running ------------------------------------------------------------------------------------------

func is_open() -> bool:
	return visible


## Plays every scene from Ending.step() on, then the credits, then the main menu.
func play() -> void:
	if _playing or not Ending.is_playing():
		return
	_playing = true
	_run += 1
	var run: int = _run
	_clear()
	_veil.modulate.a = 1.0
	show()
	EventBus.boss_fight_ended.emit(true)
	if SceneRouter.current_level_id != SceneRouter.TAVERN:
		# The road home goes on behind the picture: bag to the shelf, the day over, saved.
		SceneRouter.go_to(SceneRouter.TAVERN, &"cellar_door")
		while SceneRouter.current_level_id != SceneRouter.TAVERN:
			await get_tree().process_frame
	while SceneRouter.is_transitioning():
		await get_tree().process_frame
	if run != _run:
		return
	get_tree().paused = true
	var scenes: EndingScenes = EndingScenes.new(self)
	while Ending.is_playing():
		skipping = false
		_held = 0.0
		await scenes.play_step(Ending.step())
		skipping = false
		await fade(1.0, 0.5)
		_clear()
		if Ending.step() >= Ending.LAST:
			Ending.finish()
		else:
			Ending.advance(Ending.step() + 1)
		SaveManager.save_game()
	_playing = false
	EventBus.music_requested.emit(&"")
	finished.emit()


## The game is left in the middle of it (window closed, tests).
func stop() -> void:
	_run += 1
	if _playing:
		EventBus.music_requested.emit(&"")
	_playing = false
	hide()
	_clear()


func close() -> void:
	stop()
	get_tree().paused = false


func _clear() -> void:
	for child: Node in figures.get_children() + _glow.get_children():
		child.queue_free()
	_backdrop.texture = null
	_front.texture = null
	_veil.color = Color("0b090d")
	_speaker.text = ""
	_line.text = ""


func _input(event: InputEvent) -> void:
	if not visible or event is InputEventMouseMotion:
		return
	for action: StringName in NEXT_ACTIONS:
		if event.is_action_pressed(action) and not event.is_echo():
			_next = true
	if event.is_pressed() and not event.is_echo():
		_hint_left = HINT_TIME
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_delta = delta
	var holding: bool = SKIP_ACTIONS.any(func(action: StringName) -> bool: return Input.is_action_pressed(action))
	_held = _held + delta if holding and not skipping else 0.0
	if _held >= HOLD_TIME:
		skipping = true
		_held = 0.0
		EventBus.sfx_requested.emit(&"ui_click")
	_hint_left = maxf(_hint_left - delta, 0.0)
	_hint.modulate.a = minf(_hint_left, 1.0) * 0.9
	_hint.text = tr(&"ENDING_SKIP").format({"key": InputGlyphs.label(&"interact")}) + (" " + "·".repeat(int(_held / HOLD_TIME * 10.0)))
	_place_world()
	for light: Node in _glow.get_children():
		var seed_of: float = float(light.get_meta(&"seed"))
		(light as Sprite2D).modulate.a = float(light.get_meta(&"power")) * (1.0 + 0.07 * sin(_time * 6.1 + seed_of) + 0.05 * sin(_time * 11.7 + seed_of * 2.0))
	queue_redraw()


func _place_world() -> void:
	var at: Vector2 = (size * 0.5 - Vector2(0, BAR * 0.35) - _center * _zoom).round()
	for part: Node2D in [world, _glow]:
		part.scale = Vector2.ONE * _zoom
		part.position = at


## One frame of a scene. After stop() it never comes back.
func _frame(run: int) -> void:
	await get_tree().process_frame
	if run != _run:
		await _never


# --- what the scenes use --------------------------------------------------------------------------------

## A painted room as the backdrop, `center` of it in the middle of the screen.
func set_place(picture: String, center: Vector2, zoom: float, tint: Color) -> void:
	_backdrop.texture = load(picture) as Texture2D
	var over: String = picture.trim_suffix(".png") + "_front.png"
	_front.texture = load(over) as Texture2D if ResourceLoader.exists(over) else null
	_center = center
	_zoom = zoom
	_view += 1
	world.modulate = tint
	_place_world()


func add_figure(frames: SpriteFrames, at: Vector2, animation: StringName, faces_left: bool = false) -> AnimatedSprite2D:
	var figure: AnimatedSprite2D = AnimatedSprite2D.new()
	figure.sprite_frames = frames
	figure.offset = _offset_of(frames)
	figure.position = at
	figure.flip_h = faces_left
	figures.add_child(figure)
	pose(figure, animation)
	return figure


## The feet stay on the spot whatever the size of the picture (FIGURE_OFFSET is for 48 px).
static func _offset_of(frames: SpriteFrames) -> Vector2:
	var picture: Texture2D = frames.get_frame_texture(frames.get_animation_names()[0], 0)
	return FIGURE_OFFSET - Vector2(0, (picture.get_height() - 48) / 2.0)


## `animation`, or the nearest thing this figure can do.
func pose(figure: AnimatedSprite2D, animation: StringName) -> void:
	for name_of: StringName in [animation, &"idle_down", &"idle"]:
		if figure.sprite_frames.has_animation(name_of):
			figure.play(name_of)
			return


## Plays `animation` once, then stays in `after`; the scene goes on meanwhile.
func pose_then(figure: AnimatedSprite2D, animation: StringName, after: StringName) -> void:
	pose(figure, animation)
	figure.animation_finished.connect(func() -> void:
		if figure.animation == animation:
			pose(figure, after), CONNECT_ONE_SHOT)


func add_light(at: Vector2, radius: float, color: Color, power: float) -> Sprite2D:
	var light: Sprite2D = Sprite2D.new()
	light.texture = Vfx.light_texture()
	light.position = at
	light.scale = Vector2.ONE * radius / 32.0
	var blend: CanvasItemMaterial = CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = blend
	light.modulate = Color(color, power)
	light.set_meta(&"power", power)
	light.set_meta(&"seed", at.x * 0.7 + at.y)
	_glow.add_child(light)
	return light


## Lets `seconds` pass; over at once when the scene is being left. `tap`: a tap ends it too.
func hold(seconds: float, tap: bool = false) -> void:
	var run: int = _run
	_next = false
	var left: float = seconds
	while left > 0.0 and not skipping:
		await _frame(run)
		left -= _delta
		if tap and _next and seconds - left > TAP_AFTER:
			break
	_next = false


## One line under the picture. It stays as long as it takes to read, or until a tap.
func say(speaker_key: StringName, text_key: StringName, extra: float = 0.0) -> void:
	if skipping:
		return
	_speaker.text = tr(speaker_key) if speaker_key != &"" else ""
	_line.text = tr(text_key)
	await hold(maxf(LINE_LEAST, _line.text.length() * LINE_PER_LETTER) + 0.7 + extra, true)
	hush()


func hush() -> void:
	_speaker.text = ""
	_line.text = ""


## A line that stays until the next one or hush().
func caption(text: String) -> void:
	if not skipping:
		_speaker.text = ""
		_line.text = text


func get_line_text() -> String:
	return _line.text


func fade(to: float, seconds: float) -> void:
	var run: int = _run
	var from: float = _veil.modulate.a
	var past: float = 0.0
	while past < seconds and not skipping:
		await _frame(run)
		past += _delta
		_veil.modulate.a = lerpf(from, to, minf(past / seconds, 1.0))
	_veil.modulate.a = to


func set_veil_color(color: Color) -> void:
	_veil.color = color


## Walks a figure along a straight line; `walking` / `standing` are its animations.
func walk(figure: AnimatedSprite2D, to: Vector2, speed: float, walking: StringName, standing: StringName) -> void:
	var run: int = _run
	pose(figure, walking)
	var still: bool = not figure.sprite_frames.has_animation(walking)
	if absf(to.x - figure.position.x) > 2.0:
		figure.flip_h = to.x < figure.position.x
	var gone: float = 0.0
	while is_instance_valid(figure) and figure.position.distance_to(to) > 0.5:
		if skipping:
			figure.position = to
			break
		await _frame(run)
		if not is_instance_valid(figure):
			return
		figure.position = figure.position.move_toward(to, speed * _delta)
		gone += speed * _delta
		if still:  # people drawn standing only: a small hop, as they walk in the tavern
			figure.offset.y = FIGURE_OFFSET.y - absf(sin(gone * 0.28)) * 1.5
	if is_instance_valid(figure):
		figure.offset = _offset_of(figure.sprite_frames)
		pose(figure, standing)


## The camera drifts to `center` (and `zoom`) in `seconds`; does not hold the scene up.
func drift(center: Vector2, zoom: float, seconds: float) -> void:
	var run: int = _run
	_view += 1
	var view: int = _view
	var from: Vector2 = _center
	var from_zoom: float = _zoom
	var past: float = 0.0
	while past < seconds and not skipping:
		await _frame(run)
		if view != _view:
			return
		past += _delta
		var share: float = smoothstep(0.0, 1.0, past / seconds)
		_center = from.lerp(center, share)
		_zoom = lerpf(from_zoom, zoom, share)
