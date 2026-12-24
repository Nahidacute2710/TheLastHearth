extends SkillAction
## "Mắt Lửa" (spell slot): for 8 s hidden switches, illusory walls and faint carvings show (group
## `fire_eye_reveal`, `set_revealed(bool)`), and enemies in the Ash Fog show as outlines
## (EventBus.fire_eye_changed). Values 🧪.

const DURATION: float = 8.0
const REVEAL_GROUP: StringName = &"fire_eye_reveal"

## D1 branches 🧪.
const SIGHT: float = 200.0
const CRACK_FACTOR: float = 1.5
const GLARE_RADIUS: float = 78.0
const GLARE_STUN: float = 0.9

var time_left: float = 0.0
var _seen: Array[Enemy] = []


func activate(_direction: Vector2) -> bool:
	time_left = DURATION
	_set_active(true)
	EventBus.sfx_requested.emit(&"fire_eye")
	if is_branch(SkillLoadout.BRANCH_B):
		_glare()
	if Vfx.enabled():
		# VFX batch V6: the eyes flare, embers rise, a warm wave of sight spreads out.
		var at: Vector2 = player.global_position + Vector2(0, -14)
		SkillFx.sparks(player.get_parent(), at, Vector2.UP, 8, 50.0)
		SkillFx.shockwave(player.get_parent(), player.global_position, 60.0)
		Vfx.flash_light(player.get_parent(), at, Vfx.FIRE_YELLOW, 40.0, 1.2, 0.5)
	return true


func is_active() -> bool:
	return time_left > 0.0


func cancel() -> void:
	if time_left > 0.0:
		time_left = 0.0
		_set_active(false)


func _tick(delta: float) -> void:
	if time_left <= 0.0:
		return
	time_left -= delta
	if is_branch(SkillLoadout.BRANCH_A):
		_see_cracks()
	if time_left <= 0.0:
		_set_active(false)


## "Nhìn Thấu": whoever she sees now cracks faster.
func _see_cracks() -> void:
	for enemy: Enemy in enemies_near(get_tree(), player.global_position, SIGHT):
		if enemy.crack != null and not _seen.has(enemy):
			enemy.crack.gain_factor = CRACK_FACTOR
			_seen.append(enemy)


## "Chớp Lòa": everything close is dazzled; bosses only lose the attack they were winding up.
func _glare() -> void:
	for enemy: Enemy in enemies_near(get_tree(), player.global_position, GLARE_RADIUS):
		var worth: float = enemy.crack.habits.record(&"glare") if enemy.crack != null else 1.0
		if enemy.data is BossData or enemy.data is MiniBossData:
			if worth >= 0.6:
				enemy.interrupt_attack(0.4)
		else:
			enemy.stun(GLARE_STUN * worth)
	if Vfx.enabled():
		SkillFx.shockwave(player.get_parent(), player.global_position, GLARE_RADIUS)
		Vfx.flash_light(player.get_parent(), player.global_position, Vfx.FIRE_YELLOW, GLARE_RADIUS * 2.0, 2.0, 0.4)


func _set_active(active: bool) -> void:
	if not active:
		for enemy: Variant in _seen:
			if is_instance_valid(enemy) and (enemy as Enemy).crack != null:
				(enemy as Enemy).crack.gain_factor = 1.0
		_seen.clear()
	for node: Node in get_tree().get_nodes_in_group(REVEAL_GROUP):
		if node.has_method(&"set_revealed"):
			node.call(&"set_revealed", active)
	EventBus.fire_eye_changed.emit(active)


func _exit_tree() -> void:
	super._exit_tree()
	cancel()
