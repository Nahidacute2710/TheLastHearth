class_name PlayerSkills
extends Node2D
## Maren's three skill slots (C1, docs/redesign/SKILLS.md): one action node per equipped skill,
## cooldowns per slot, Warmth spent through GameState. Only works on an expedition.

## A skill was used (HUD).
signal skill_used(slot: SkillData.Slot)
## A press failed for lack of Warmth or cooldown (HUD flashes the slot).
signal skill_failed(slot: SkillData.Slot)

var _actions: Dictionary[SkillData.Slot, SkillAction] = {}
var _cooldowns: Dictionary[SkillData.Slot, float] = {}
## C6.4: seconds each slot stays forgotten (Hollow Celebrant's Ash Marks).
var _forgotten: Dictionary[int, float] = {}


func _ready() -> void:
	EventBus.skills_changed.connect(_rebuild)
	EventBus.skill_slot_forgotten.connect(func(slot: int, seconds: float) -> void: _forgotten[slot] = seconds)
	_rebuild()


func _physics_process(delta: float) -> void:
	for slot: SkillData.Slot in _cooldowns:
		_cooldowns[slot] = maxf(_cooldowns[slot] - delta, 0.0)
	for slot: int in _forgotten:
		_forgotten[slot] = maxf(_forgotten[slot] - delta, 0.0)


func is_forgotten(slot: SkillData.Slot) -> bool:
	return _forgotten.get(slot, 0.0) > 0.0


## Uses the skill in `slot` toward `direction`. Returns true when it started.
func use_slot(slot: SkillData.Slot, direction: Vector2) -> bool:
	var action: SkillAction = _actions.get(slot) as SkillAction
	if action == null or not SceneRouter.in_expedition() or is_busy():
		return false
	if action.can_chain() and not is_forgotten(slot):
		return action.chain(direction)
	var cost: int = GameState.blessings.skill_cost(action.skill)
	if is_forgotten(slot) or get_cooldown(slot) > 0.0 or not GameState.can_afford_warmth(cost):
		EventBus.sfx_requested.emit(&"skill_fail")
		skill_failed.emit(slot)
		EventBus.skill_failed.emit(slot)
		return false
	if not action.activate(direction):
		return false
	GameState.spend_warmth(cost)
	_cooldowns[slot] = action.skill.cooldown
	skill_used.emit(slot)
	EventBus.skill_used.emit(slot, action.skill.cooldown)
	return true


func get_action(slot: SkillData.Slot) -> SkillAction:
	return _actions.get(slot) as SkillAction


func get_cooldown(slot: SkillData.Slot) -> float:
	return _cooldowns.get(slot, 0.0)


## 0..1 of the slot's cooldown still to wait (HUD).
func get_cooldown_ratio(slot: SkillData.Slot) -> float:
	var action: SkillAction = get_action(slot)
	if action == null or action.skill.cooldown <= 0.0:
		return 0.0
	return clampf(get_cooldown(slot) / action.skill.cooldown, 0.0, 1.0)


func reset_cooldowns() -> void:
	for slot: SkillData.Slot in _cooldowns:
		_cooldowns[slot] = 0.0
		EventBus.skill_used.emit(slot, 0.0)


func is_busy() -> bool:
	for slot: SkillData.Slot in _actions:
		if _actions[slot].is_busy():
			return true
	return false


func move_factor() -> float:
	var factor: float = 1.0
	for slot: SkillData.Slot in _actions:
		if _actions[slot].is_busy():
			factor = minf(factor, _actions[slot].move_factor())
	return factor


## Maren was hit: running skills that can be interrupted stop.
func on_owner_hurt() -> void:
	for slot: SkillData.Slot in _actions:
		_actions[slot].interrupt()


func cancel_all() -> void:
	for slot: SkillData.Slot in _actions:
		_actions[slot].cancel()


## Equipped skills changed (altar, unlock, load): one action node per equipped slot.
func _rebuild() -> void:
	for slot: SkillData.Slot in SkillLoadout.SLOT_KEYS:
		var skill: SkillData = GameState.skills.get_equipped(slot)
		var current: SkillAction = _actions.get(slot) as SkillAction
		if current != null and skill != null and current.skill.id == skill.id:
			continue
		if current != null:
			current.cancel()
			current.queue_free()
			_actions.erase(slot)
		if skill == null:
			continue
		var script: GDScript = load(skill.action_script) as GDScript
		if script == null:
			push_error("PlayerSkills: skill '%s' has no action script" % skill.id)
			continue
		var action: SkillAction = script.new() as SkillAction
		action.player = owner as Player if owner != null else get_parent() as Player
		action.skill = skill
		action.name = String(skill.id).to_pascal_case()
		add_child(action)
		_actions[slot] = action
