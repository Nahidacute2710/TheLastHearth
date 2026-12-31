class_name WeaponSpecial
extends Node2D
## Base of a weapon's special move (C1, right mouse button). PlayerAttack creates one child per
## carried weapon (WeaponData.special_id) and forwards the special presses to it. A special has its
## own cooldown and never costs Warmth. Sub-classes override the hooks below.

## Set by PlayerAttack when it creates the special.
var attack: PlayerAttack = null
var weapon: WeaponData = null
var cooldown_left: float = 0.0
## D7: throws that take no time of their own so far (the art plays one move for each).
var throws: int = 0


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta * GameState.blessings.special_cooldown_speed(), 0.0)
	_tick(delta)


## Special button pressed toward `direction`. Returns true when something started.
func press(_direction: Vector2) -> bool:
	return false


## Special button released (hold specials).
func release() -> void:
	pass


## D2: the attack button while the special keeps the weapon away.
func on_attack_pressed() -> void:
	pass


## D2: Maren just dodged.
func on_dodged() -> void:
	pass


## D2: a backstab landed.
func on_backstab() -> void:
	pass


## D2: the weapon has just come back to her hand: an attack now keeps the beat. True when it did.
func catch_beat() -> bool:
	return false


## D2: true while a press belongs to the special even inside a combo (the pickaxe is out there).
func takes_every_press() -> bool:
	return false


## True while the special is running (blocks normal attacks and another special).
func is_busy() -> bool:
	return false


## True while normal attacks are impossible (also when idle, e.g. the thrown knife is away).
func blocks_attack() -> bool:
	return is_busy()


## True while hits do not stagger Maren (she still takes damage).
func is_uninterruptible() -> bool:
	return false


## Movement speed multiplier while it runs (or while it changes how Maren moves).
func move_factor() -> float:
	return 1.0



## Maren was hit. Returns true when the special was interrupted.
func interrupt() -> bool:
	return false


## Stops everything at once (dodge, weapon change, death). No cooldown penalty by default.
func cancel() -> void:
	pass


## 0..1 of the cooldown still to wait (HUD).
func get_cooldown_ratio() -> float:
	return clampf(cooldown_left / maxf(weapon.special_cooldown if weapon != null else 1.0, 0.01), 0.0, 1.0)


## D7: what Maren's body does while the special runs: a move of the art ("special", "charge2",
## "spinning", "f3"), &"" = nothing of its own.
func art_move() -> StringName:
	return &""


## D7: 0..1 along that move's 7 frames (2 wind-up, 2 strike, 3 recovery); < 0 = it plays by itself.
func art_progress() -> float:
	return -1.0


## D7: the weapon is out there, not in her hand.
func is_weapon_away() -> bool:
	return false


func _tick(_delta: float) -> void:
	pass


## A monitoring circle that overlaps enemy hurtboxes (specials deal their hits by hand, each tick).
func make_area(radius: float) -> Area2D:
	return CombatArea.make_area(radius)


## Creature hurtboxes (not ore veins or trunks) overlapping `area` now.
static func creatures_in(area: Area2D) -> Array[HurtboxComponent]:
	return CombatArea.creatures_in(area)


## One hit on a creature from `from`, reported like a weapon hit. Returns true when it landed.
func hit_creature(hurtbox: HurtboxComponent, damage: int, from: Vector2, knockback: float, effects: HitEffects = null, crit: bool = false) -> bool:
	var source: Node2D = attack.owner as Node2D if attack != null else null
	if not CombatArea.hit(hurtbox, damage, from, knockback, source, effects):
		return false
	if attack != null:
		attack.report_special_hit(hurtbox, crit, damage)
	return true


## Knocks enemy projectiles within `radius` of `center` out of the air. Returns how many.
func shoot_down_projectiles(center: Vector2, radius: float) -> int:
	return CombatArea.shoot_down_projectiles(get_tree() if is_inside_tree() else null, center, radius)
