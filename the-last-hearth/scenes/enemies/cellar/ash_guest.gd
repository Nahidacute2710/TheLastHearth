class_name AshGuest
extends Enemy
## The ash of one of the tavern's regulars (D4, CELLAR_DESIGN.md §3). It does not want to fight: it
## follows Maren slowly and asks one question over and over, a picture of a dish over its head.
## E gives it that dish (lunch box first, then the shelf upstairs); or it is cracked and relit like any
## Hollow. Either way it remembers one lamp of the inn, for the four lamps of H1-07, and is at rest for
## good. It holds no door shut and never wounds: struck, it clings to her (violet) and its question
## costs Warmth. It cannot be killed, only opened.
## In group "ash_guests"; in "enemies" only while it is angry.

signal remembered(by_dish: bool)

const GROUP: StringName = &"ash_guests"
const FLAG: String = "cellar_guest_%s"
const ASK_EVERY: float = 6.0
const FOLLOW_FROM: float = 46.0
const REMEMBER_WARMTH: int = 30
const HOLD_REACH: float = 26.0
const HOLD_TIME: float = 1.4
const HOLD_FACTOR: float = 0.25
const QUESTION_COST: int = 12
const TORN_LOOSE: float = 0.9
const BUBBLE_AT: Vector2 = Vector2(0, -62)
const ASK_COLOR: Color = Color(0.82, 0.9, 1.0)

## The regular it is the ash of: his dish is the answer.
@export var customer: CustomerData
@export var frames: SpriteFrames
## One of the regulars' own: &"traveler", &"miner", &"hunter", &"courier".
@export var guest_id: StringName = &""

var angry: bool = false
var holding: bool = false

var _ask_left: float = 1.6
var _bubble: Node2D = null
var _talk: Interactable = null
var _time: float = 0.0


func _ready() -> void:
	(get_node("%Sprite") as Sprite2D).set_meta(ArtSwapper.META_FRAMES, frames)
	super._ready()
	remove_from_group(&"enemies")
	add_to_group(GROUP)
	_talk = WorldProp.make_interactable(self, 24.0, &"PROMPT_GIVE_DISH")
	_talk.interacted.connect(_offer)
	_bubble = Node2D.new()
	_bubble.position = BUBBLE_AT
	_bubble.z_as_relative = false
	_bubble.z_index = Vfx.Z_WARNING
	Vfx.make_unshaded(_bubble)
	_bubble.draw.connect(_draw_bubble)
	add_child(_bubble)


func _make_moves() -> Array[EnemyMove]:
	return [
		EnemyMove.make(&"hold", 0.75, HOLD_TIME, 0.9).near(0.0, HOLD_REACH).arc(HOLD_REACH, 45.0).hurts(0, 0.0).weighs(2.0, 3.0, 2).unblockable() \
				.strikes(_take_hold).runs(_keep_hold).finishes(_let_go),
		EnemyMove.make(&"question", 0.95, 0.1, 1.0).near(20.0, 90.0).circle(40.0, 0.0).hurts(0, 0.0).weighs(1.2, 5.0, 1).unblockable().sounds(&"name_whisper").strikes(_plead),
	]


static func flag_of(id: StringName) -> StringName:
	return StringName(FLAG % id)


## The lamp this one remembers, as a line for the board in H1-07.
static func clue_key(id: StringName) -> StringName:
	return StringName("CELLAR_CLUE_" + String(id).to_upper())


## Where its dish would come from now: the lunch box, the shelf, or nowhere (null).
func dish_source() -> StringName:
	if customer == null or customer.wanted_item == null:
		return &""
	if GameState.lunchbox.has(customer.wanted_item):
		return &"lunchbox"
	return &"stash" if GameState.stash.count_of(customer.wanted_item) > 0 else &""


func _offer(actor: Node2D) -> void:
	if angry or is_dead():
		return
	var dish: ItemData = customer.wanted_item
	match dish_source():
		&"lunchbox":
			GameState.lunchbox.erase(dish)
			EventBus.lunchbox_changed.emit()
		&"stash":
			GameState.stash.remove(dish, 1)
		_:
			EventBus.toast_requested.emit(tr(&"TOAST_GUEST_NO_DISH") % tr(dish.name_key))
			EventBus.sfx_requested.emit(&"skill_fail")
			return
	EventBus.toast_requested.emit(tr(&"TOAST_GUEST_DISH") % tr(dish.name_key))
	EventBus.sfx_requested.emit(&"hearth_kindle")
	face(actor.global_position - global_position)
	_remember(true)


## Somebody again, for a moment: they say what they remember, and go up like the others.
func _remember(by_dish: bool) -> void:
	_talk.enabled = false
	EventBus.interactable_unavailable.emit(_talk)
	_bubble.visible = false
	GameState.world.set_flag(flag_of(guest_id))
	EventBus.toast_requested.emit(tr(&"TOAST_GUEST_LAMP"))
	EventBus.autosave_requested.emit()
	remembered.emit(by_dish)
	if by_dish:
		GameState.add_warmth(REMEMBER_WARMTH)
		EventBus.enemy_relit.emit(data, global_position)
		_say_memory(5.0)
		_relit = true
		FreedSoul.spawn(get_parent(), self)
		_health.take_damage(maxi(_health.current_health, 1))


func relit(by: Player) -> void:
	if not can_be_relit():
		return
	_remember(false)
	super.relit(by)


func _say_memory(seconds: float) -> void:
	WorldText.farewell(self, tr(clue_key(guest_id)), MEMORY_COLOR, maxf(seconds, 5.0))


## No blow ends it: at the last breath it opens instead.
func _outlives_blow() -> bool:
	if _relit or _crumbling:
		return false
	if not is_shattered() and crack != null:
		_open_up.call_deferred()
	return true


func _open_up() -> void:
	if not is_dead() and not is_shattered():
		crack.add(data.crack_capacity * 2.0)


# --- asking -----------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_time += delta
	super._physics_process(delta)
	_bubble.visible = not angry and not is_dead() and not is_shattered()
	_bubble.queue_redraw()


func _process_idle(delta: float) -> void:
	velocity = Vector2.ZERO
	if not can_see_target(data.detection_radius):
		return
	var gap: Vector2 = target.global_position - global_position
	face(gap)
	if gap.length() > FOLLOW_FROM and global_position.distance_to(home_position) < 120.0:
		_walk_to(target.global_position, data.move_speed * 0.55)
	_ask(delta)


func _ask(delta: float) -> void:
	_ask_left -= delta
	if _ask_left <= 0.0:
		_ask_left = ASK_EVERY
		WorldText.over(self, tr(StringName("CELLAR_ASK_" + String(guest_id).to_upper())), ASK_COLOR, 3.4, false, 22.0)


## The doors never wake it: it was never asleep.
func wake(_player: Node2D) -> void:
	pass


func _change_state(new_state: State) -> void:
	super._change_state(new_state)
	if new_state == State.IDLE and angry:
		_calm_down()
	elif new_state in [State.HURT, State.CHASE] and not angry and is_inside_tree():
		angry = true
		add_to_group(&"enemies")
		_talk.enabled = false
		EventBus.interactable_unavailable.emit(_talk)


func _calm_down() -> void:
	angry = false
	remove_from_group(&"enemies")
	_talk.enabled = true
	_ask_left = 1.0


# --- when struck ------------------------------------------------------------------------------------

func _plead() -> void:
	WorldText.over(self, tr(StringName("CELLAR_ASK_" + String(guest_id).to_upper())), ASK_COLOR, 2.0)
	var maren: Player = target as Player
	if maren != null and moves.current != null and moves.current.covers(maren.global_position - global_position, moves.aim) and maren.time_since_dodge > 0.25:
		GameState.spend_warmth(mini(GameState.get_warmth(), QUESTION_COST))
		EventBus.sfx_requested.emit(&"wisp_puff")


func _take_hold() -> void:
	var maren: Player = target as Player
	holding = maren != null and not maren.is_dead() and maren.time_since_dodge > 0.25 \
			and moves.current.covers(maren.global_position - global_position, moves.aim)
	if not holding:
		moves.finish()


func _keep_hold(_delta: float) -> void:
	var maren: Player = target as Player
	if not holding:
		return
	if maren == null or maren.is_dead():
		moves.finish()
	elif maren.time_since_dodge < 0.12 or maren.global_position.distance_to(global_position) > HOLD_REACH * 2.0:
		moves.cancel()
		holding = false
		stun(TORN_LOOSE, true)
	else:
		maren.wade(HOLD_FACTOR)
		var gap: Vector2 = maren.global_position - global_position
		velocity = gap.normalized() * data.move_speed if gap.length() > 16.0 else Vector2.ZERO
		queue_redraw()


func _let_go() -> void:
	holding = false
	queue_redraw()


func _cancel_attack() -> void:
	super._cancel_attack()
	_let_go()


func _draw() -> void:
	if holding and target != null and is_instance_valid(target):
		var hand: Vector2 = to_local(target.global_position) + Vector2(0, -12)
		draw_line(Vector2(0, -20), hand, Color(0.18, 0.2, 0.28), 4.0)
		draw_line(Vector2(0, -20), hand, Color(0.55, 0.62, 0.72), 2.0)


## What it is missing, in a bubble; gold rim when Maren has it.
func _draw_bubble() -> void:
	if customer == null or customer.wanted_item == null:
		return
	var at: Vector2 = Vector2(0, roundf(sin(_time * 2.0)))
	var has_it: bool = dish_source() != &""
	_bubble.draw_circle(at, 11.0, Color("1c1622"))
	_bubble.draw_circle(at, 10.0, Color("e3e1da") if has_it else Color("8e8c8a"))
	if has_it:
		_bubble.draw_arc(at, 11.0, 0.0, TAU, 24, Color("ffd35c"), 1.5)
	for i: int in 2:
		_bubble.draw_circle(at + Vector2(-2 - i * 2, 13 + i * 4), 2.0 - i, Color("e3e1da"))
	var icon: Texture2D = customer.wanted_item.icon
	if icon != null:
		_bubble.draw_texture(icon, at - icon.get_size() * 0.5)
