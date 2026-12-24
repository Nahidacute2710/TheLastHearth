class_name WarmRing
extends Node2D
## The "Hơi Ấm Lan" ring (C1, reworked 2026-12-12): a warm circle left where Maren stood. While she
## is inside she heals 1 every HEAL_EVERY seconds (MAX_HEALS per ring); Hollow inside are slowed
## and hesitate (longer wind-ups); bosses only slow a little. Values 🧪 (SKILLS.md §3 #10).

signal faded

const GROUP: StringName = &"warm_rings"
const RADIUS: float = 48.0
## D1 branches 🧪.
const HEARTH_HEAL_EVERY: float = 0.9
const HOME_CRACK: float = 10.0
const DURATION: float = 6.0
const HEAL_EVERY: float = 1.5
const MAX_HEALS: int = 4
const SLOW: float = 0.4
const WINDUP_STRETCH: float = 1.3
const BOSS_SLOW: float = 0.15
## How long one frame of warmth lasts on an enemy (refreshed every frame while inside).
const LINGER: float = 0.1
const GLOW_COLOR: Color = Color(1.0, 0.62, 0.25)
const EMBER_COLOR: Color = Color(1.0, 0.8, 0.4)
const HEAL_COLOR: Color = Color(0.55, 0.95, 0.45)
const FLAMES: int = 16
const LIGHT_ENERGY: float = 0.6
const EMBERS: int = 14

var player: Player = null
var time_left: float = DURATION
var heals: int = 0
## "Bếp Nhỏ": heals faster, her Stance comes back twice as fast.
var is_hearth: bool = false
## "Gọi Về": the Hollow inside slowly crack.
var calls_home: bool = false

var _inside_time: float = 0.0
var _light: PointLight2D = null


func _ready() -> void:
	add_to_group(GROUP)
	tree_exiting.connect(func() -> void: _steady(false))
	z_index = -1
	Vfx.make_emissive(self)
	_light = Vfx.steady_light(self, Vector2.ZERO, Vfx.FIRE_YELLOW, RADIUS * 1.6, LIGHT_ENERGY)


func _physics_process(delta: float) -> void:
	time_left -= delta
	queue_redraw()
	if _light != null:
		_light.energy = LIGHT_ENERGY * clampf(time_left / 0.6, 0.0, 1.0) * (0.85 + 0.15 * sin(time_left * 11.0))
	if time_left <= 0.0:
		faded.emit()
		queue_free()
		return
	_steady(is_hearth and has_player_inside())
	_warm_enemies(delta)
	_warm_player(delta)


func has_player_inside() -> bool:
	return player != null and is_instance_valid(player) and player.global_position.distance_to(global_position) <= RADIUS


func _warm_player(delta: float) -> void:
	if heals >= MAX_HEALS or not has_player_inside():
		return
	_inside_time += delta
	if _inside_time < _heal_every():
		return
	_inside_time -= _heal_every()
	var health: HealthComponent = player.get_health()
	if health.is_dead() or health.current_health >= health.max_health:
		return
	health.heal(1)
	heals += 1
	EventBus.sfx_requested.emit(&"warm_crackle")
	var number: DamageNumber = DamageNumber.new()
	number.amount = 1
	number.prefix = "+"
	number.color_override = HEAL_COLOR
	get_parent().add_child(number)
	number.global_position = player.global_position + Vector2(0, -18)


func _heal_every() -> float:
	return HEARTH_HEAL_EVERY if is_hearth else HEAL_EVERY


func _steady(on: bool) -> void:
	if is_hearth and is_instance_valid(player):
		player.stance_regen_factor = 2.0 if on else 1.0


func _warm_enemies(delta: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or enemy.global_position.distance_to(global_position) > RADIUS:
			continue
		if calls_home and enemy.data.hollow:
			enemy.add_crack(HOME_CRACK * delta * (0.4 if enemy.data is BossData or enemy.data is MiniBossData else 1.0))
		if enemy.data is BossData:
			enemy.apply_warmth(BOSS_SLOW, 1.0, LINGER)
		else:
			enemy.apply_warmth(SLOW, WINDUP_STRETCH, LINGER)


func _draw() -> void:
	var fade: float = clampf(time_left / 0.6, 0.0, 1.0)
	var pulse: float = 0.85 + 0.15 * sin(time_left * 5.0)
	draw_circle(Vector2.ZERO, RADIUS, Color(GLOW_COLOR, 0.12 * fade * pulse))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 48, Color(GLOW_COLOR, 0.7 * fade), 1.5)
	draw_arc(Vector2.ZERO, RADIUS * 0.6, 0.0, TAU, 32, Color(GLOW_COLOR, 0.25 * fade), 1.0)
	if Vfx.enabled():
		# VFX batch V6: warm flames dancing around the ring.
		SkillFx.draw_flames(self, Vector2.ZERO, RADIUS, FLAMES, DURATION - time_left, 6.0, 0.85 * fade)
	# Rising embers: fixed spots per index, each looping upward on its own phase.
	for i: int in EMBERS:
		var angle: float = TAU * float(i) / EMBERS + float(i) * 0.7
		var spread: float = RADIUS * (0.25 + 0.7 * fmod(float(i) * 0.37, 1.0))
		var phase: float = fmod((DURATION - time_left) * 0.8 + float(i) * 0.29, 1.0)
		var at: Vector2 = Vector2(cos(angle), sin(angle) * 0.6) * spread + Vector2(0, -14.0 * phase)
		draw_circle(at, 1.0, Color(EMBER_COLOR, (1.0 - phase) * fade))
