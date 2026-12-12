extends WeaponSpecial
## Kitchen Cleaver special "Ném Dao Rồi Gọi Về" (C1): throw the cleaver toward the cursor; it pierces,
## comes back by itself (or on a second press) and cuts again on the way back. While it is away Maren
## is unarmed (no normal attacks) and runs 10 % faster. Cooldown starts when she catches it.
## Values 🧪 (docs/redesign/WEAPONS.md §3.2).

const SPEED: float = 260.0
const RANGE: float = 120.0
const HANG_TIME: float = 0.2
## Damage of each pass; a backstab adds WeaponData.backstab_bonus (1 → 3).
const PASS_DAMAGE: int = 1
const UNARMED_MOVE_FACTOR: float = 1.1

var knife: ThrownKnife = null


func press(direction: Vector2) -> bool:
	if knife != null:
		knife.recall()
		return true
	if cooldown_left > 0.0:
		return false
	knife = ThrownKnife.new()
	knife.special = self
	knife.holder = attack.owner as Node2D
	knife.speed = SPEED
	knife.distance_left = RANGE
	knife.hang_time = HANG_TIME
	knife.damage = PASS_DAMAGE + GameState.get_food_damage_bonus() + GameState.blessings.knife_bonus()
	knife.backstab_bonus = weapon.backstab_bonus
	knife.backstab_cone = weapon.backstab_cone
	knife.caught.connect(_on_caught)
	var level: Node = SceneRouter.get_current_level()
	(level if level != null else get_tree().current_scene).add_child(knife)
	knife.launch(attack.global_position, direction)
	attack.rotation = knife.direction.angle()
	EventBus.sfx_requested.emit(&"knife_throw")
	return true


## The knife being away is not "busy": Maren moves and dodges freely, she just cannot attack.
func blocks_attack() -> bool:
	return knife != null


func move_factor() -> float:
	return UNARMED_MOVE_FACTOR if knife != null else 1.0


func is_knife_out() -> bool:
	return knife != null


## Weapon change, death or leaving the level: the knife is back in hand at once (no cooldown penalty).
func cancel() -> void:
	if knife != null and is_instance_valid(knife):
		knife.caught.disconnect(_on_caught)
		knife.queue_free()
	if knife != null:
		cooldown_left = weapon.special_cooldown
	knife = null


func _exit_tree() -> void:
	cancel()


func _on_caught() -> void:
	knife = null
	cooldown_left = weapon.special_cooldown
	EventBus.sfx_requested.emit(&"pickup")
