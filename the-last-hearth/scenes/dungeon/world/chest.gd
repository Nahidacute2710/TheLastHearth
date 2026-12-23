class_name Chest
extends WorldProp
## A chest on a fixed floor (C2, MINE_LEVEL_DESIGN.md): opened once for good, never refilled. A
## locked chest needs the world flag `key` (a key found on the same floor). Items drop as pickups
## (they go to the bag and follow the usual death rule); `grants` are world flags set at once
## (recipe scrolls, blueprints: C4 turns them into real unlocks) with a toast each (`notes`).

const PICKUP_SCENE: PackedScene = preload("res://scenes/items/pickup.tscn")
const SPREAD: float = 14.0
const ART_DIR: String = "res://assets/environments/mine/"

@export var items: Array[ItemData] = []
@export var counts: PackedInt32Array = []
@export var key: StringName = &""
@export var grants: PackedStringArray = []
## Translation keys toasted on opening (what the grants are), one per grant.
@export var notes: PackedStringArray = []
@export var warmth: int = 0


func _init() -> void:
	prompt_key = &"PROMPT_OPEN_CHEST"


func is_locked() -> bool:
	return key != &"" and not GameState.world.has(key)


## Opens it (drops, flags, toasts). Returns false when already open or locked.
func open() -> bool:
	if is_done() or is_locked():
		return false
	for i: int in items.size():
		var pickup: Pickup = PICKUP_SCENE.instantiate() as Pickup
		pickup.item = items[i]
		pickup.count = counts[i] if i < counts.size() else 1
		pickup.position = position + Vector2(SPREAD, 0).rotated(TAU * float(i) / maxf(items.size(), 1.0) + 0.5) + Vector2(0, 12)
		get_parent().add_child(pickup)
	WorldProp.give_grants(grants)
	for note: String in notes:
		EventBus.toast_requested.emit(tr(&"TOAST_CHEST_FOUND") % tr(StringName(note)))
	if warmth > 0:
		GameState.add_warmth(warmth)
	EventBus.sfx_requested.emit(&"chest_open")
	mark_done()
	return true


func _restore() -> void:
	set_usable(not is_done())


func _use(_actor: Node2D) -> void:
	if is_locked():
		EventBus.toast_requested.emit(tr(&"TOAST_CHEST_LOCKED"))
		EventBus.sfx_requested.emit(&"skill_fail")
		return
	open()


func _draw() -> void:
	var art: String = "%senv_chest_%s%s.png" % [ART_DIR, "locked_" if key != &"" else "", "open" if is_done() else "closed"]
	if ArtStyle.draw(self, art, Vector2(-8, -14)):
		return
	var lid: Color = Color(0.45, 0.3, 0.16) if not is_done() else Color(0.25, 0.18, 0.1)
	draw_rect(Rect2(-9, -10, 18, 12), Color(0.35, 0.22, 0.12))
	draw_rect(Rect2(-9, -14 if not is_done() else -18, 18, 5), lid)
	if key != &"":
		draw_rect(Rect2(-2, -8, 4, 5), Color(0.85, 0.7, 0.3) if not is_done() else Color(0.4, 0.35, 0.2))
