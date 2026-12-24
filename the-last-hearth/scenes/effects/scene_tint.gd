class_name SceneTint
extends CanvasModulate
## VFX batch V5: the room's colour shifts redder as a boss fight goes deeper (one per level). A
## short flash at each phase change, then a steady cast; back to normal when the fight ends.

const FADE: float = 0.8

static var current: SceneTint = null

var _fading: bool = false


static func set_phase(enemy: Node, number: int) -> void:
	var level: Node = SceneRouter.get_current_level()
	if level == null or number < 2:
		return
	if current == null or not is_instance_valid(current) or current.get_parent() != level:
		current = SceneTint.new()
		level.add_child(current)
	# Phong cách v2: the tint replaces the level's ambient modulate, so it carries the ambient too.
	var ambient: Color = SceneLight.ambient()
	var target: Color = PhaseFx.TINTS[clampi(number - 2, 0, PhaseFx.TINTS.size() - 1)] * ambient
	current.color = PhaseFx.TINT_FLASH * ambient
	var tween: Tween = current.create_tween()
	tween.tween_property(current, "color", target, FADE)
	if enemy is Enemy and not (enemy as Enemy).get_health().died.is_connected(current._on_died):
		(enemy as Enemy).get_health().died.connect(current._on_died)


func _ready() -> void:
	name = "SceneTint"
	SceneLight.refresh_current.call_deferred()
	EventBus.boss_fight_ended.connect(func(_defeated: bool) -> void: _on_died())
	EventBus.art_style_changed.connect(func(use_new: bool) -> void:
		if not use_new:
			queue_free())


func _on_died() -> void:
	if is_queued_for_deletion() or _fading:
		return
	_fading = true
	# Keeps fading while a first-kill letter pauses the game.
	var tween: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "color", SceneLight.ambient(), 1.2)
	tween.tween_callback(queue_free)


func _exit_tree() -> void:
	if current == self:
		current = null
	SceneLight.refresh_current.call_deferred()
