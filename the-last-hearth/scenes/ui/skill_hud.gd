extends Control
## C1 HUD part: the Warmth bar under the health pips and the three skill slots at the bottom left.
## The first slot is the carried weapon's special (right mouse button) with its cooldown shade.
## Only on an expedition. A slot with no skill is hidden; one Maren cannot afford is dimmed; a
## failed press flashes it. Key names come from the input map; no other words.

const BAR_SIZE: Vector2 = Vector2(100.0, 4.0)
const BAR_COLOR: Color = Color(1.0, 0.55, 0.15)
const BAR_EMPTY: Color = Color(0.22, 0.15, 0.1)
const BAR_MARK: Color = Color(0.0862745, 0.0784314, 0.109804)
const OUTLINE_COLOR: Color = Color(0.0862745, 0.0784314, 0.109804)
const SLOT_SIZE: float = 20.0
## Lô Art Thử Nghiệm: drawn icons / bar (ArtStyle "Mới"); the code drawing stays as the placeholder.
const SKILL_ART: String = "res://assets/ui/skills/ui_skill_%s.png"
## A10: the special of each weapon has its own icon; without one the slot shows the placeholder square.
const SPECIAL_ART: String = "res://assets/ui/skills/ui_special_%s.png"
const WARMTH_ART: String = "res://assets/ui/hud/ui_warmth_bar_%s.png"
## D1: wide enough for a short key name under each slot without touching the next one.
const SLOT_GAP: float = 12.0
## Heights (px) of the cost line above a slot and of the key name below it.
const COST_HEIGHT: float = 12.0
const KEY_HEIGHT: float = 12.0
const LABEL_FONT: Font = preload("res://resources/ui/fnt_hud.tres")
const LABEL_SIZE: int = 10
## Slots sit at the bottom left of the 640×360 view (the HUD is at 8, 8).
const SLOTS_ORIGIN: Vector2 = Vector2(4.0, 306.0)
const SLOT_BG: Color = Color(0.12, 0.1, 0.12, 0.85)
const SLOT_DIM: Color = Color(0.35, 0.35, 0.35, 1.0)
const FAIL_COLOR: Color = Color(0.9, 0.2, 0.15)
const COOLDOWN_SHADE: Color = Color(0.0, 0.0, 0.0, 0.6)
const FLASH_TIME: float = 0.35
const SPECIAL_COLOR: Color = Color(0.85, 0.85, 0.8)
## C5: the bar while Warmth is frozen (Ash Antler fire ring).
const FROZEN_COLOR: Color = Color(0.55, 0.75, 1.0)
## C6.4: ash over a slot that is about to be forgotten / is forgotten.
const ASH_COLOR: Color = Color(0.62, 0.64, 0.68)
## D4: how long a slot shines after its name was called back.
const CALLED_TIME: float = 1.2
const ACTIONS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3"]

var warmth: int = 0
var warmth_max: int = SkillLoadout.WARMTH_MAX

var _cooldown_left: Dictionary[int, float] = {}
var _cooldown_total: Dictionary[int, float] = {}
var _flash_left: Dictionary[int, float] = {}
## Last drawn special cooldown (0..1), polled from the player's weapon special.
var _special_ratio: float = 0.0
## D2: which finisher the special button would give now (0 = the special).
var finisher: int = 0
var _has_special: bool = false
var _special_id: StringName = &""
var _frozen_left: float = 0.0
## C6.4: slot -> seconds of notice left before it is forgotten / seconds it stays forgotten.
var _fading: Dictionary[int, float] = {}
var _forgotten: Dictionary[int, float] = {}
## D4: slots whose names the Breath ate (only the picture: the buttons still work), and the glow of
## the ones just called back (seconds left).
var _eaten: Array[StringName] = []
var _called: Dictionary[StringName, float] = {}


func _ready() -> void:
	clip_contents = false
	EventBus.warmth_changed.connect(_on_warmth_changed)
	EventBus.skills_changed.connect(queue_redraw)
	EventBus.input_device_changed.connect(func(_pad: bool) -> void: queue_redraw())
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.skill_used.connect(_on_skill_used)
	ArtStyle.watch(self)
	EventBus.skill_failed.connect(_on_skill_failed)
	EventBus.warmth_frozen.connect(_on_warmth_frozen)
	EventBus.skill_slot_fading.connect(func(slot: int, seconds: float) -> void:
		_fading[slot] = seconds
		queue_redraw())
	EventBus.skill_slot_forgotten.connect(func(slot: int, seconds: float) -> void:
		_fading[slot] = 0.0
		_forgotten[slot] = seconds
		queue_redraw())
	EventBus.names_eaten.connect(func(slots: Array[StringName]) -> void:
		_eaten = slots.duplicate()
		queue_redraw())
	EventBus.name_returned.connect(func(slot: StringName) -> void:
		_eaten.erase(slot)
		_called[slot] = CALLED_TIME
		queue_redraw())
	EventBus.weapon_equipped.connect(func(_weapon: WeaponData) -> void: queue_redraw())
	EventBus.lunchbox_changed.connect(queue_redraw)
	warmth = GameState.get_warmth()
	_on_level_changed(SceneRouter.current_level_id)


func _process(delta: float) -> void:
	var busy: bool = _poll_special()
	for slot: int in _cooldown_left.keys():
		_cooldown_left[slot] = maxf(_cooldown_left[slot] - delta, 0.0)
		busy = busy or _cooldown_left[slot] > 0.0
	for slot: int in _flash_left.keys():
		_flash_left[slot] = maxf(_flash_left[slot] - delta, 0.0)
		busy = busy or _flash_left[slot] > 0.0
	for left: Dictionary in [_fading, _forgotten]:
		for slot: int in left:
			if float(left[slot]) > 0.0:
				left[slot] = maxf(float(left[slot]) - delta, 0.0)
				busy = true
	for slot: StringName in _called.keys():
		_called[slot] -= delta
		if _called[slot] <= 0.0:
			_called.erase(slot)
		busy = true
	if _frozen_left > 0.0:
		_frozen_left = maxf(_frozen_left - delta, 0.0)
		busy = true
	if busy:
		queue_redraw()


## Shown value of the bar (tests).
func get_shown_warmth() -> int:
	return warmth


## State of a slot as drawn (tests): visible, affordable, cooling, flashing, skill id.
func get_slot_state(slot: int) -> Dictionary:
	var skill: SkillData = GameState.skills.get_equipped(slot)
	return {
		"visible": visible and skill != null,
		"skill": skill.id if skill != null else &"",
		"affordable": skill != null and warmth >= skill.warmth_cost,
		"cooling": _cooldown_left.get(slot, 0.0) > 0.0,
		"flashing": _flash_left.get(slot, 0.0) > 0.0,
		"fading": _fading.get(slot, 0.0) > 0.0,
		"forgotten": _forgotten.get(slot, 0.0) > 0.0,
	}


## C4.1: the Warmth bar shows once Maren knows her first Tàn Lửa (UNLOCKS.md §1).
func is_warmth_shown() -> bool:
	return visible and GameState.skills.has_any()


## State of the special slot as drawn (tests): visible, cooldown ratio, icon (null = the
## placeholder square).
func get_special_state() -> Dictionary:
	return {"visible": visible and _has_special, "cooldown": _special_ratio, "icon": _special_icon()}


func _poll_special() -> bool:
	var special: WeaponSpecial = null
	var ready_finisher: int = 0
	if visible:
		var level: Level = SceneRouter.get_current_level()
		var player: Player = level.get_player() if level != null else null
		special = player.get_attack().get_special() if player != null else null
		ready_finisher = player.get_attack().finisher_ready() if player != null else 0
	var ratio: float = special.get_cooldown_ratio() if special != null else 0.0
	var weapon: WeaponData = GameState.get_active_weapon()
	var id: StringName = weapon.special_id if special != null and weapon != null else &""
	var changed: bool = (special != null) != _has_special or id != _special_id or not is_equal_approx(ratio, _special_ratio) or ready_finisher != finisher
	finisher = ready_finisher
	_special_id = id
	_has_special = special != null
	_special_ratio = ratio
	return changed


## D4: slots shown grey because their names were eaten (tests).
func get_eaten_slots() -> Array[StringName]:
	return _eaten


## Ash over a slot whose name was eaten: the shape shows through, nothing else does.
func _draw_name_state(rect: Rect2, slot: StringName) -> void:
	if _eaten.has(slot):
		draw_rect(rect.grow(1.0), Color(0.42, 0.44, 0.48, 0.86))
		for i: int in 11:
			draw_rect(Rect2(rect.position + Vector2((i * 7) % 18, (i * 5) % 17), Vector2(2, 2)), ASH_COLOR)
	elif _called.has(slot):
		var share: float = _called[slot] / CALLED_TIME
		draw_rect(rect.grow(2.0 + 5.0 * (1.0 - share)), Color(1.0, 0.85, 0.4, share), false, 2.0)
		draw_rect(rect, Color(1.0, 0.9, 0.6, 0.5 * share))


func _on_warmth_changed(value: int, maximum: int) -> void:
	warmth = value
	warmth_max = maxi(maximum, 1)
	queue_redraw()


func _on_level_changed(level_id: StringName) -> void:
	visible = SceneRouter.is_expedition(level_id)
	_cooldown_left.clear()
	_flash_left.clear()
	_fading.clear()
	_forgotten.clear()
	_eaten.clear()
	_called.clear()
	queue_redraw()


func _on_skill_used(slot: int, cooldown: float) -> void:
	_cooldown_left[slot] = cooldown
	_cooldown_total[slot] = maxf(cooldown, 0.01)
	queue_redraw()


func is_frozen_shown() -> bool:
	return _frozen_left > 0.0


func _on_warmth_frozen(seconds: float) -> void:
	_frozen_left = seconds
	queue_redraw()


func _on_skill_failed(slot: int) -> void:
	_flash_left[slot] = FLASH_TIME
	queue_redraw()


func _draw() -> void:
	if is_warmth_shown():
		_draw_bar()
	var index: int = 0
	if _has_special:
		_draw_special(SLOTS_ORIGIN)
		_draw_name_state(Rect2(SLOTS_ORIGIN, Vector2(SLOT_SIZE, SLOT_SIZE)), &"special")
		index += 1
	for slot: int in ACTIONS.size():
		var skill: SkillData = GameState.skills.get_equipped(slot)
		if skill != null:
			_draw_slot(SLOTS_ORIGIN + Vector2(index * (SLOT_SIZE + SLOT_GAP), 0.0), slot, skill)
			_draw_name_state(_slot_rect(index), StringName("skill_%d" % slot))
			index += 1
	if GameState.second_weapon != null:
		_draw_item_slot(index, WeaponBranchLook.icon(GameState.second_weapon), &"swap_weapon", "")
		_draw_name_state(_slot_rect(index), &"second")
		index += 1
	if not GameState.lunchbox.is_empty():
		_draw_item_slot(index, GameState.lunchbox[0].icon, &"lunch", "×%d" % GameState.lunchbox.size())
		_draw_name_state(_slot_rect(index), &"lunch")


func _slot_rect(index: int) -> Rect2:
	return Rect2(SLOTS_ORIGIN + Vector2(index * (SLOT_SIZE + SLOT_GAP), 0.0), Vector2(SLOT_SIZE, SLOT_SIZE))


## D1: the weapon on her back and the lunch box, after the skills.
func _draw_item_slot(index: int, icon: Texture2D, action: StringName, count: String) -> void:
	var at: Vector2 = SLOTS_ORIGIN + Vector2(index * (SLOT_SIZE + SLOT_GAP), 0.0)
	var rect: Rect2 = Rect2(at, Vector2(SLOT_SIZE, SLOT_SIZE))
	draw_rect(rect.grow(1.0), OUTLINE_COLOR)
	draw_rect(rect, SLOT_BG)
	if icon != null:
		draw_texture_rect(icon, Rect2(at + Vector2(2.0, 2.0), Vector2(16.0, 16.0)), false)
	if count != "":
		_draw_label(cost_rect(at), count)
	_draw_label(key_rect(at), InputGlyphs.short_label(action))


## What the item slots show (tests): ids of the weapon on her back and of the next dish.
func get_item_slots() -> Dictionary:
	return {
		"second": GameState.second_weapon.id if visible and GameState.second_weapon != null else &"",
		"lunch": GameState.lunchbox[0].id if visible and not GameState.lunchbox.is_empty() else &"",
		"lunch_count": GameState.lunchbox.size() if visible else 0,
	}


func _draw_bar() -> void:
	var fill: float = BAR_SIZE.x * clampf(float(warmth) / float(warmth_max), 0.0, 1.0)
	var empty_art: Texture2D = ArtStyle.texture(WARMTH_ART % "empty")
	var full_art: Texture2D = ArtStyle.texture(WARMTH_ART % "full")
	if empty_art != null and full_art != null and _frozen_left <= 0.0:
		draw_rect(Rect2(Vector2.ZERO, BAR_SIZE).grow(1.0), OUTLINE_COLOR)
		draw_texture(empty_art, Vector2.ZERO)
		var width: float = floorf(fill)
		draw_texture_rect_region(full_art, Rect2(Vector2.ZERO, Vector2(width, BAR_SIZE.y)), Rect2(Vector2.ZERO, Vector2(width, BAR_SIZE.y)))
		return
	var rect: Rect2 = Rect2(Vector2.ZERO, BAR_SIZE)
	draw_rect(rect.grow(1.0), OUTLINE_COLOR)
	draw_rect(rect, BAR_EMPTY)
	draw_rect(Rect2(Vector2.ZERO, Vector2(fill, BAR_SIZE.y)), FROZEN_COLOR if _frozen_left > 0.0 else BAR_COLOR)
	for mark: int in range(1, 4):
		var x: float = BAR_SIZE.x * mark / 4.0
		draw_line(Vector2(x, 0.0), Vector2(x, BAR_SIZE.y), BAR_MARK, 1.0)


func _draw_slot(at: Vector2, slot: int, skill: SkillData) -> void:
	var fading: bool = _fading.get(slot, 0.0) > 0.0
	if fading:
		at.x += 1.0 if fmod(_fading[slot], 0.12) < 0.06 else -1.0
	var rect: Rect2 = Rect2(at, Vector2(SLOT_SIZE, SLOT_SIZE))
	if _forgotten.get(slot, 0.0) > 0.0:
		_draw_forgotten(rect, _forgotten[slot])
		return
	var flashing: bool = _flash_left.get(slot, 0.0) > 0.0
	draw_rect(rect.grow(1.0), FAIL_COLOR if flashing else OUTLINE_COLOR)
	draw_rect(rect, SLOT_BG)
	if fading:
		draw_rect(rect.grow(2.0), ASH_COLOR, false, 2.0)
	var affordable: bool = warmth >= skill.warmth_cost
	var art: Texture2D = ArtStyle.texture(SKILL_ART % skill.id)
	if art != null:
		draw_texture(art, at + Vector2(2.0, 2.0), Color.WHITE if affordable else Color(SLOT_DIM, 1.0))
	else:
		draw_circle(rect.get_center(), SLOT_SIZE * 0.3, skill.icon_color if affordable else skill.icon_color * SLOT_DIM)
	var cooling: float = _cooldown_left.get(slot, 0.0)
	if cooling > 0.0:
		var ratio: float = cooling / _cooldown_total.get(slot, 1.0)
		draw_rect(Rect2(at, Vector2(SLOT_SIZE, SLOT_SIZE * ratio)), COOLDOWN_SHADE)
	_draw_label(cost_rect(at), str(skill.warmth_cost), BAR_COLOR if affordable else SLOT_DIM)
	_draw_label(key_rect(at), InputGlyphs.short_label(ACTIONS[slot]))


## Where the cost and the key name of a slot at `at` are drawn (tests: they never touch the icon
## or the next slot).
static func cost_rect(at: Vector2) -> Rect2:
	return Rect2(at + Vector2(-SLOT_GAP * 0.5 + 1.0, -COST_HEIGHT - 1.0), Vector2(SLOT_SIZE + SLOT_GAP - 2.0, COST_HEIGHT))


static func key_rect(at: Vector2) -> Rect2:
	return Rect2(at + Vector2(-SLOT_GAP * 0.5 + 1.0, SLOT_SIZE + 2.0), Vector2(SLOT_SIZE + SLOT_GAP - 2.0, KEY_HEIGHT))


func _draw_label(rect: Rect2, text: String, color: Color = Color.WHITE) -> void:
	var width: float = LABEL_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE).x
	var at: Vector2 = Vector2(roundf(rect.position.x + (rect.size.x - width) * 0.5), rect.end.y - 3.0)
	draw_string_outline(LABEL_FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE, 4, OUTLINE_COLOR)
	draw_string(LABEL_FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE, color)


## C6.4: a forgotten slot: grey ash over an empty name, with the seconds left.
func _draw_forgotten(rect: Rect2, seconds: float) -> void:
	draw_rect(rect.grow(2.0), ASH_COLOR)
	draw_rect(rect, Color(0.3, 0.31, 0.34))
	for i: int in 9:
		draw_rect(Rect2(rect.position + Vector2((i * 7) % 18, (i * 5) % 17), Vector2(2, 2)), ASH_COLOR)
	draw_string(get_theme_default_font(), rect.position + Vector2(0.0, 14.0), str(ceili(seconds)), HORIZONTAL_ALIGNMENT_CENTER, SLOT_SIZE, 10)


func _draw_special(at: Vector2) -> void:
	var rect: Rect2 = Rect2(at, Vector2(SLOT_SIZE, SLOT_SIZE))
	draw_rect(rect.grow(1.0), OUTLINE_COLOR)
	draw_rect(rect, SLOT_BG)
	var art: Texture2D = _special_icon()
	if art != null:
		draw_texture(art, at + Vector2(2.0, 2.0))
	else:
		draw_rect(Rect2(rect.get_center() - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), SPECIAL_COLOR)
	if _special_ratio > 0.0:
		draw_rect(Rect2(at, Vector2(SLOT_SIZE, SLOT_SIZE * _special_ratio)), COOLDOWN_SHADE)
	# D2: mid-combo the button gives finisher 1, 2 or 3: as many bright pips on the slot.
	for i: int in finisher:
		draw_rect(Rect2(at + Vector2(2.0 + i * 6.0, 1.0), Vector2(5.0, 4.0)), OUTLINE_COLOR)
		draw_rect(Rect2(at + Vector2(3.0 + i * 6.0, 2.0), Vector2(3.0, 2.0)), Color(1.0, 0.85, 0.4))
	_draw_label(key_rect(at), InputGlyphs.short_label(&"special"))


func _special_icon() -> Texture2D:
	return ArtStyle.texture(SPECIAL_ART % _special_id) if _special_id != &"" else null
