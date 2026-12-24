class_name FloorGate
extends WorldProp
## What fills a non-open doorway of a fixed floor (C2): a bolted one-way door, a locked gate, a
## fence a puzzle breaks, or today's rubble. Rotated so +x points from room `a` into room `b`;
## `body_size` covers the 2-tile-deep, 4-tile-wide doorway. Opening is kept (flag_id = the link's
## open flag), rubble never opens (it is gone the next day).

## C6.5: doors of the Hearthkeepers, opened by the Guild Seal.
const SEAL_KEY: StringName = &"key_guild_seal"

enum Kind { ONE_WAY, KEY_GATE, FLAG_GATE, RUBBLE }

signal opened

@export var kind: Kind = Kind.KEY_GATE
## KEY_GATE: key flag needed; FLAG_GATE: flag that opens it.
@export var key: StringName = &""


func _init() -> void:
	body_size = Vector2(32, 64)


func _ready() -> void:
	prompt_key = &"PROMPT_OPEN_GATE"
	super._ready()
	if kind == Kind.FLAG_GATE:
		GameState.world.changed.connect(_on_world_changed)


func is_open() -> bool:
	return kind != Kind.RUBBLE and is_done()


## Opens it for good when it can be opened by `actor` (null = forced: debug, tests).
func try_open(actor: Node2D) -> bool:
	if is_open() or kind == Kind.RUBBLE:
		return false
	if actor != null:
		match kind:
			Kind.ONE_WAY:
				# The bolt is on room a's side: -x in the gate's frame.
				if to_local(actor.global_position).x > 0.0:
					EventBus.toast_requested.emit(tr(&"TOAST_DOOR_BOLTED"))
					return false
			Kind.KEY_GATE:
				if not GameState.world.has(key):
					EventBus.toast_requested.emit(tr(&"TOAST_GATE_NEED_SEAL" if key == SEAL_KEY else &"TOAST_GATE_NEED_KEY"))
					EventBus.sfx_requested.emit(&"skill_fail")
					return false
			Kind.FLAG_GATE:
				return false
	EventBus.sfx_requested.emit(&"gate_open")
	mark_done()
	opened.emit()
	return true


func _restore() -> void:
	var open: bool = is_open()
	set_solid(not open)
	set_usable(not open and kind in [Kind.ONE_WAY, Kind.KEY_GATE])


func _use(actor: Node2D) -> void:
	try_open(actor)


func _on_world_changed(id: StringName, _value: int) -> void:
	if id == key and not is_open():
		try_open(null)


func _draw() -> void:
	if ArtStyle.draw(self, ("res://assets/environments/ruins/env_ruins_gate_%s.png" if key == SEAL_KEY and not is_open() else "res://assets/environments/mine/env_mine_gate_%s.png") % _art_name(), Vector2(-16, -32)):
		return
	if is_open():
		draw_rect(Rect2(-16, -32, 32, 4), Color(0.3, 0.25, 0.2))
		draw_rect(Rect2(-16, 28, 32, 4), Color(0.3, 0.25, 0.2))
		return
	match kind:
		Kind.ONE_WAY:
			draw_rect(Rect2(-6, -32, 12, 64), Color(0.4, 0.27, 0.15))
			draw_rect(Rect2(-14, -4, 8, 8), Color(0.7, 0.7, 0.75))
		Kind.KEY_GATE:
			for i: int in 5:
				draw_rect(Rect2(-3, -30 + i * 13, 6, 10), Color(0.55, 0.5, 0.45))
			draw_rect(Rect2(-12, -6, 24, 12), Color(0.85, 0.65, 0.3) if key == &"key_copper" else Color(0.6, 0.62, 0.68))
		Kind.FLAG_GATE:
			for i: int in 4:
				draw_line(Vector2(-8, -30 + i * 16), Vector2(8, -18 + i * 16), Color(0.5, 0.36, 0.2), 4.0)
		Kind.RUBBLE:
			for i: int in 6:
				draw_circle(Vector2((i % 2) * 10 - 5, -26 + i * 10), 8.0, Color(0.38, 0.34, 0.32))


func _art_name() -> String:
	if is_open():
		return "open"
	match kind:
		Kind.ONE_WAY:
			return "door"
		Kind.KEY_GATE:
			if key == SEAL_KEY:
				return "seal"
			return "copper" if key == &"key_copper" else "iron"
		Kind.FLAG_GATE:
			return "fence"
	return "rubble"
