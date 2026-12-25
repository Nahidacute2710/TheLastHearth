class_name AshFog
extends Node2D
## Ash Fog (R1): the forest is dark except within `vision_radius` of the player, in rooms whose
## lantern is lit (for the rest of the run) and around extra lights (R4: the boss's antlers).
## Enemies in the dark are hidden. Telegraphs stay readable: an enemy winding up is shown above the
## fog (its wind-up sound plays anyway), and telegraph lines, ground markers and projectiles of the
## forest enemies draw above FOG_Z.
## The look is one rectangle over the layout with resources/shaders/ash_fog.gdshader; what is lit is
## decided here (is_point_lit), so it can be tested without rendering.

## Fog draws above entities (z 0) and below telegraphs (z FOG_Z + 1 and up).
const FOG_Z: int = 3
const ABOVE_FOG_Z: int = FOG_Z + 1
## Height of a boss's head over its feet (px).
const TALL_HEAD: float = 56.0
const MAX_LIT_ROOMS: int = 16
const MAX_LIGHTS: int = 10
## Tint of an enemy seen through the fog with "Mắt Lửa" (placeholder for an outline shader).
const SHUT_IN_OUTLINE: Color = Color(0.62, 0.78, 1.0, 0.4)
const FIRE_EYE_OUTLINE: Color = Color(1.0, 0.8, 0.35, 0.45)
## D2: the rooms are painted and one screen big: the haze lets the place through (never the creatures
## in it), so a dark room still reads as a wood with something moving in it.
## A10: the haze of each floor, so a floor is known before a lantern burns: ash grey, sap brown, moon
## blue.
const HAZE: Dictionary[int, Color] = {
	1: Color(0.27, 0.25, 0.24, 0.52),
	2: Color(0.30, 0.33, 0.38, 0.56),
	3: Color(0.22, 0.20, 0.10, 0.52),
	4: Color(0.10, 0.17, 0.30, 0.52),
}
const HAZE_PLACEHOLDER: Color = Color(0.086, 0.078, 0.11, 0.9)
## The tree shapes in it.
const SHAPE: Dictionary[int, Color] = {
	1: Color(0.06, 0.06, 0.08, 0.88),
	2: Color(0.07, 0.04, 0.04, 0.88),
	3: Color(0.05, 0.06, 0.04, 0.88),
	4: Color(0.04, 0.07, 0.14, 0.88),
}
const SHAPE_SHADER: Shader = preload("res://resources/shaders/ash_fog_trees.gdshader")
const SHADER: Shader = preload("res://resources/shaders/ash_fog.gdshader")

## Clear sight around the player (px) 🧪. A food buff can add to it (GameState.get_food_fog_vision_bonus).
@export var vision_radius: float = 124.0
## Width of the soft edge of the clear circle (px) 🧪.
@export var softness: float = 44.0
## Phase 2 of the boss (R4) multiplies the player's clear radius by this (thicker fog).
## Set by the forest: the doors that shut during a fight (RoomLock; typed loosely, naming it here
## closes a load cycle through the Chest's pickup scene).
var room_lock: Node2D = null
var thickness_factor: float = 1.0
## C1: "Mắt Lửa" is on: enemies in the dark show as faint outlines above the fog.
var fire_eye: bool = false

var _target: Node2D = null
var _bounds: Rect2 = Rect2()
var _lit_rooms: Array[Rect2] = []
## id -> Vector3(x, y, radius) in global px.
var _lights: Dictionary[StringName, Vector3] = {}
var _material: ShaderMaterial = null
var _shape_material: ShaderMaterial = null
var _floor_number: int = 1


func _ready() -> void:
	z_as_relative = false
	z_index = FOG_Z
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material = _material
	_shape_material = ShaderMaterial.new()
	_shape_material.shader = SHAPE_SHADER
	EventBus.art_style_changed.connect(func(_use_new: bool) -> void: _apply_haze())
	EventBus.fire_eye_changed.connect(_on_fire_eye_changed)


func setup(target: Node2D, bounds: Rect2, floor_number: int = 1) -> void:
	_target = target
	_bounds = bounds
	_floor_number = clampi(floor_number, 1, HAZE.size())
	_apply_haze()
	queue_redraw()


## The haze as drawn now (tests).
func get_haze() -> Color:
	return HAZE[_floor_number] if ArtStyle.use_new else HAZE_PLACEHOLDER


## Material for the tree shapes: cleared by the same light as the fog.
func get_shape_material() -> ShaderMaterial:
	return _shape_material


func _apply_haze() -> void:
	_material.set_shader_parameter(&"fog_color", get_haze())
	_shape_material.set_shader_parameter(&"shape_color", SHAPE[_floor_number])


func _process(_delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	_update_material()
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null:
			_update_enemy(enemy)


func get_vision_radius() -> float:
	return (vision_radius + GameState.get_food_fog_vision_bonus()) * thickness_factor * GameState.blessings.fog_sight_factor()


## Lights a room for the rest of the run (global rect).
func light_room(rect: Rect2) -> void:
	if _lit_rooms.has(rect):
		return
	if _lit_rooms.size() >= MAX_LIT_ROOMS:
		push_warning("AshFog: more than %d lit rooms." % MAX_LIT_ROOMS)
		return
	_lit_rooms.append(rect)


func is_room_lit(rect: Rect2) -> bool:
	return _lit_rooms.has(rect)


## Adds or moves a round light (global position, radius px). An empty radius removes it.
func set_light(id: StringName, at: Vector2, radius: float) -> void:
	if radius <= 0.0:
		_lights.erase(id)
	elif _lights.has(id) or _lights.size() < MAX_LIGHTS:
		_lights[id] = Vector3(at.x, at.y, radius)


## True when `point` (global) can be seen: near the player, in a lit room or near an extra light.
func is_point_lit(point: Vector2) -> bool:
	if _target != null and is_instance_valid(_target) and point.distance_to(_target.global_position) <= get_vision_radius():
		return true
	for rect: Rect2 in _lit_rooms:
		if rect.has_point(point):
			return true
	for light: Vector3 in _lights.values():
		if point.distance_to(Vector2(light.x, light.y)) <= light.z:
			return true
	return false


## Shown in the light, or while showing a telegraph (then drawn above the fog).
func _update_enemy(enemy: Enemy) -> void:
	var lit: bool = is_point_lit(enemy.global_position)
	var telegraphing: bool = enemy.is_telegraphing()
	# D2: roots shut the room until everybody in it is down, so whoever is left is dimly there: one
	# rooted in a dark corner must not keep Maren searching.
	var shut_in: bool = room_lock != null and bool(room_lock.call(&"holds", enemy.global_position))
	var outlined: bool = (fire_eye or shut_in) and not lit and not telegraphing
	enemy.visible = lit or telegraphing or outlined or enemy.is_dead()
	# A9: a boss is taller than the edge of the light: when its feet show, so does its head.
	var tall: bool = lit and enemy.is_in_group(FightCamera.BOSS_GROUP) and not is_point_lit(enemy.global_position - Vector2(0.0, TALL_HEAD))
	# D2: the end of a boss is for seeing, wherever it happens.
	var ending: bool = enemy.is_dead() and enemy.is_big()
	enemy.z_index = ABOVE_FOG_Z if tall or ending or ((telegraphing or outlined) and not lit) else 0
	enemy.modulate = (FIRE_EYE_OUTLINE if fire_eye else SHUT_IN_OUTLINE) if outlined else Color.WHITE


func _update_material() -> void:
	_set_both(&"player_pos", _target.global_position)
	_set_both(&"radius", get_vision_radius())
	_set_both(&"softness", softness)
	var rects: Array[Vector4] = []
	for rect: Rect2 in _lit_rooms:
		rects.append(Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	while rects.size() < MAX_LIT_ROOMS:
		rects.append(Vector4.ZERO)
	_set_both(&"lit_rects", rects)
	_set_both(&"lit_count", _lit_rooms.size())
	var lights: Array[Vector3] = []
	lights.assign(_lights.values())
	while lights.size() < MAX_LIGHTS:
		lights.append(Vector3.ZERO)
	_set_both(&"lights", lights)
	_set_both(&"light_count", _lights.size())


func _set_both(parameter: StringName, value: Variant) -> void:
	_material.set_shader_parameter(parameter, value)
	_shape_material.set_shader_parameter(parameter, value)


func _draw() -> void:
	if _bounds.size != Vector2.ZERO:
		draw_rect(Rect2(to_local(_bounds.position), _bounds.size), Color.WHITE)


func _on_fire_eye_changed(active: bool) -> void:
	fire_eye = active
