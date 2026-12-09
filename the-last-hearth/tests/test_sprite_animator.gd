extends "res://tests/test_case.gd"
## VS-B prep: tools/build_sprite_frames.py output (fixture in tests/fixtures/sprite_sheet/) and
## SpriteAnimator, which plays art animations by reading the body's state only.

const FRAMES: String = "res://tests/fixtures/sprite_sheet/enm_test_dummy_frames.tres"
const MINER_SCENE: String = "res://scenes/enemies/hollow_miner.tscn"

var _miner: Enemy = null


func after_each() -> void:
	if _miner != null and is_instance_valid(_miner):
		_miner.queue_free()
	_miner = null
	await super.after_each()


func test_built_sprite_frames_have_directions_rates_and_regions() -> void:
	var frames: SpriteFrames = load(FRAMES) as SpriteFrames
	check(frames != null, "the generated SpriteFrames loads")
	for anim: StringName in [&"walk_down", &"walk_up", &"walk_side", &"attack"]:
		check(frames.has_animation(anim), "has %s" % anim)
	check_eq(frames.get_frame_count(&"walk_up"), 2, "walk: 2 frames per direction")
	check_eq(frames.get_frame_count(&"attack"), 3, "attack: one row of 3 frames")
	check_eq((frames.get_frame_texture(&"walk_up", 1) as AtlasTexture).region, Rect2(8, 8, 8, 8), "row 2 is up, column 2 is frame 2")
	check_eq(frames.get_animation_speed(&"walk_side"), 10.0, "walk at 10 FPS (ART_BIBLE)")
	check(frames.get_animation_loop(&"walk_down") and not frames.get_animation_loop(&"attack"), "walk loops, attack plays once")


func _animated_miner() -> SpriteAnimator:
	_miner = (load(MINER_SCENE) as PackedScene).instantiate() as Enemy
	tree.root.add_child(_miner)
	_miner.set_physics_process(false)
	var animator: SpriteAnimator = SpriteAnimator.new()
	animator.sprite_frames = load(FRAMES) as SpriteFrames
	animator.set_physics_process(false)
	_miner.get_node("%Sprite").add_child(animator)
	await wait_physics(1)
	return animator


func test_animator_follows_the_enemy_state_without_gameplay_calls() -> void:
	var animator: SpriteAnimator = await _animated_miner()
	_miner.velocity = Vector2(-30, 0)
	animator.refresh()
	check_eq(animator.animation, &"walk_side", "walking left plays the side walk")
	check(animator.flip_h, "flipped to face left")
	_miner.velocity = Vector2(0, -30)
	animator.refresh()
	check_eq(animator.animation, &"walk_up", "walking up")
	check(not animator.flip_h, "up is not flipped")
	_miner.velocity = Vector2.ZERO
	_miner.state = Enemy.State.WINDUP
	animator.refresh()
	check_eq(animator.animation, &"attack", "no windup art: falls back to attack")
	var natural: float = 3.0 / animator.sprite_frames.get_animation_speed(&"attack")
	check(is_equal_approx(animator.speed_scale, natural / _miner.data.windup_time), "the wind-up art lasts exactly windup_time")
	_miner.state = Enemy.State.DEAD
	animator.refresh()
	check_eq(animator.animation, &"attack", "no death, hurt or idle art at all: keeps the current animation")



## BUG-002 rule: the animator holds its body; freeing the body mid-game must not error.
func test_animator_with_freed_body_does_nothing() -> void:
	var animator: SpriteAnimator = await _animated_miner()
	animator.get_parent().remove_child(animator)
	tree.root.add_child(animator)
	_miner.free()
	animator.refresh()
	await wait_physics(2)
	check(is_instance_valid(animator), "still fine after its body was freed")
	animator.queue_free()
