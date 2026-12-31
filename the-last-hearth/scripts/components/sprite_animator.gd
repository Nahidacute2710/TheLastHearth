class_name SpriteAnimator
extends AnimatedSprite2D
## VS-B: plays the art animations of the character body it belongs to, by READING its state only
## (Player.state / PlayerAttack, Enemy.state, velocity). Gameplay code never calls it.
##
## How to use (ART_BIBLE mục 10, ASSET_GUIDELINES mục 9): keep the body's "Sprite" (Sprite2D, the
## node gameplay code tints and rotates), clear its texture, and add this as its child with a
## SpriteFrames built by tools/build_sprite_frames.py. The child inherits the tint and rotation.
##
## Animation names: "<action>_<dir>" with dir = down / up / side (side faces right; facing left
## flips it), or just "<action>" for art drawn in one direction. A missing action falls back along
## FALLBACK, so a character with only "idle" still works. Wind-ups and attacks are sped up or
## slowed down to last exactly as long as the gameplay timing (data.windup_time, swing_duration).

const FALLBACK: Dictionary = {
	&"walk": &"idle",
	&"windup": &"attack",
	&"attack": &"idle",
	&"charge": &"attack",
	&"dodge": &"walk",
	&"stunned": &"hurt",
	&"hurt": &"idle",
	&"death": &"hurt",
}
## Below this speed (px/s) the body counts as standing.
const MOVING_SPEED: float = 5.0
const KNEEL_DROP: float = 0.24
const KNEEL_HEAD: float = 0.34
## Lô Art Thử Nghiệm: a weapon with its own combo art plays "<prefix><step>" (pick1, pick2...) for
## each combo step, falling back to "attack" when that animation is missing.
const COMBO_ART: Dictionary = {&"rusty_pickaxe": "pick"}

var _body: CharacterBody2D = null
var _facing: Vector2 = Vector2.DOWN
var _last_action: StringName = &""
var _last_variant: StringName = &""
## D7: Maren's rigged moves (null for everyone else and for her older looks).
var _maren: MarenArt = null
## D7, creatures: the picture chosen for this moment, whether the creature itself asked for it, and
## whether the picture of the blow ended before the blow did (EnemyArt).
var _gesture: StringName = &""
var _asked: bool = false
var _ran_out: bool = false


func _ready() -> void:
	var node: Node = get_parent()
	while node != null and not node is CharacterBody2D:
		node = node.get_parent()
	_body = node as CharacterBody2D


func _physics_process(delta: float) -> void:
	refresh(delta)


func get_player() -> Player:
	return _body as Player


## Picks and plays the animation for the body's current state. Public for tests.
func refresh(delta: float = 0.0) -> void:
	if sprite_frames == null:
		return
	if _body == null or not is_instance_valid(_body):
		_play_folk()
		return
	if _body is Enemy and (_body as Enemy).kneeling:
		_kneel()
		return
	if _body is Player and MarenArt.fits(sprite_frames):
		_play_maren(delta)
		return
	var action: StringName = current_action()
	_facing = _facing_direction(action)
	var dir: StringName = direction_name(_facing)
	var variant: StringName = action_variant(action)
	var anim: StringName = &""
	if _body is Enemy:
		anim = _enemy_animation(_body as Enemy, action, dir)
		variant = _gesture
	elif variant != action:
		anim = resolve(variant, dir)
	if anim == &"":
		anim = resolve(action, dir)
	if anim == &"":
		return
	flip_h = dir == &"side" and _facing.x < 0.0
	var duration: float = _action_duration(action)
	if duration > 0.0 and not sprite_frames.get_animation_loop(anim):
		var natural: float = sprite_frames.get_frame_count(anim) / maxf(sprite_frames.get_animation_speed(anim), 0.001)
		speed_scale = natural / duration
	else:
		speed_scale = EnemyArt.step_speed(_body as Enemy) if action == &"walk" and _body is Enemy else 1.0
	var restarted: bool = action != _last_action or variant != _last_variant
	_last_action = action
	_last_variant = variant
	if animation != anim or restarted or (not is_playing() and sprite_frames.get_animation_loop(anim)):
		play(anim)
		if restarted:
			frame = 0
			frame_progress = 0.0


## Phong cách v2 S2: a figure without a body, somebody of the inn. D7: does what FolkPose says.
func _play_folk() -> void:
	var sprite: Sprite2D = get_parent() as Sprite2D
	var action: StringName = FolkPose.of(sprite) if sprite != null else FolkPose.STAND
	var heading: Vector2 = FolkPose.heading_of(sprite) if sprite != null else Vector2.ZERO
	var dir: StringName = direction_name(heading) if action == FolkPose.WALK else &"down"
	var wanted: StringName = resolve(action, dir)
	if wanted == &"" or not sprite_frames.has_animation(wanted):
		wanted = resolve(&"idle", &"down")
	if wanted == &"":
		return
	flip_h = heading.x < 0.0 if action == FolkPose.WALK and dir == &"side" else sprite != null and sprite.flip_h
	if animation != wanted or not is_playing():
		play(wanted)


## D7: the first of the pictures EnemyArt wishes for that this art has, the boss's phase look first.
func _enemy_animation(enemy: Enemy, action: StringName, dir: StringName) -> StringName:
	var look: int = int(enemy.call(&"art_phase")) if enemy.has_method(&"art_phase") else 1
	# A long rush: once the picture of the blow is over the legs take over.
	_ran_out = enemy.state == Enemy.State.ATTACK and (_ran_out or (String(_gesture).begins_with("attack") and not is_playing()))
	var wishes: Array[StringName] = EnemyArt.wishes(enemy, sprite_frames, action, _asked, _ran_out)
	for suffix: String in (["_p%d" % look, ""] if look > 1 else [""]):
		for wish: StringName in wishes:
			for anim: StringName in [StringName("%s%s_%s" % [wish, suffix, dir]), StringName("%s%s" % [wish, suffix])]:
				if sprite_frames.has_animation(anim):
					_gesture = wish
					return anim
	_gesture = action
	return &""


## D7: her moves are chosen by MarenArt; a blow shows the frame its phase asks for.
func _play_maren(delta: float) -> void:
	if _maren == null:
		_maren = MarenArt.new(_body as Player)
		_maren.facing = _facing
		add_child(HeldWeapon.new())
	_maren.choose(delta)
	_facing = _maren.facing
	var anim: StringName = resolve(_maren.action, direction_name(_facing))
	if anim == &"":
		return
	flip_h = direction_name(_facing) == &"side" and _facing.x < 0.0
	# Player lays the placeholder on its side when she dies; her own picture of it lies already.
	rotation = -(get_parent() as Node2D).rotation if _maren.action == &"death" else 0.0
	var restarted: bool = _maren.action != _last_action
	_last_action = _maren.action
	if _maren.frame >= 0:
		if animation != anim:
			animation = anim
		pause()
		frame = mini(_maren.frame, sprite_frames.get_frame_count(anim) - 1)
	else:
		speed_scale = _maren.speed
		if _maren.duration > 0.0:
			speed_scale = sprite_frames.get_frame_count(anim) / maxf(sprite_frames.get_animation_speed(anim), 0.001) / _maren.duration
		if restarted:
			play(anim)
			set_frame_and_progress(0, 0.0)
		elif animation != anim:
			# The same move seen from another side goes on where it was.
			var at: int = frame
			var part: float = frame_progress
			play(anim)
			set_frame_and_progress(mini(at, sprite_frames.get_frame_count(anim) - 1), part)
		elif not is_playing() and sprite_frames.get_animation_loop(anim):
			play(anim)
	(get_node(^"HeldWeapon") as HeldWeapon).place()


## D2: on his knees, facing us, head down. Drawn once from his standing picture when the art has no
## "kneel" of its own: the coat comes down over the legs.
func _kneel() -> void:
	speed_scale = 1.0
	flip_h = false
	if _body.has_method(&"ending_frame"):
		var own_scene: Array = _body.call(&"ending_frame")
		if sprite_frames.has_animation(own_scene[0]):
			flip_h = own_scene[2]
			animation = own_scene[0]
			frame = own_scene[1]
			pause()
			return
	if not sprite_frames.has_animation(&"kneel"):
		var standing: StringName = resolve(action_variant(&"idle"), &"down")
		if standing == &"":
			standing = resolve(&"idle", &"down")
		if standing == &"":
			return
		var own: SpriteFrames = sprite_frames.duplicate() as SpriteFrames
		own.add_animation(&"kneel")
		own.add_frame(&"kneel", kneeling_picture(own.get_frame_texture(standing, 0)))
		sprite_frames = own
	if animation != &"kneel":
		play(&"kneel")


## `texture` with everything above the shins moved down by KNEEL_DROP of the figure's height.
static func kneeling_picture(texture: Texture2D) -> Texture2D:
	var image: Image = texture.get_image() if texture != null else null
	if image == null or image.is_empty():
		return texture
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var used: Rect2i = image.get_used_rect()
	var drop: int = roundi(used.size.y * KNEEL_DROP)
	var head: int = roundi(used.size.y * KNEEL_HEAD)
	var out: Image = Image.create(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	var feet: int = used.end.y
	# The feet stay, tucked under him; then the body, lower; then the head, bowed a little more.
	out.blit_rect(image, Rect2i(0, feet - drop / 2, image.get_width(), drop / 2), Vector2i(0, feet - drop / 2))
	out.blend_rect(image, Rect2i(0, used.position.y + head, image.get_width(), used.size.y - head - drop), Vector2i(0, used.position.y + head + drop))
	out.blend_rect(image, Rect2i(0, used.position.y, image.get_width(), head), Vector2i(0, used.position.y + drop + 2))
	return ImageTexture.create_from_image(out)


## The gameplay action the body is doing now (before fallbacks).
func current_action() -> StringName:
	_asked = false
	if _body is Player:
		var player: Player = _body as Player
		match player.state:
			Player.State.DEAD:
				return &"death"
			Player.State.DODGE:
				# D6.1: she is held there while the lantern is up, but she stands.
				return &"idle" if player.get_relight().is_active() else &"dodge"
			Player.State.KNOCKBACK:
				return &"hurt"
		var attack: Node = _body.get_node_or_null(^"%WeaponPivot")
		if attack != null and attack.has_method(&"is_swinging") and attack.call(&"is_swinging"):
			return &"attack"
		if attack != null and attack.has_method(&"is_charging") and attack.call(&"is_charging"):
			return &"charge"
	elif _body is Enemy:
		if (_body as Enemy).state == Enemy.State.DEAD and (_body as Enemy).ending_pose != &"":
			return (_body as Enemy).ending_pose
		# C6: a creature with moves its states cannot tell apart names the animation itself.
		if _body.has_method(&"art_action") and ((_body as Enemy).state != Enemy.State.DEAD or _body.get(&"leaving") == true):
			var own: StringName = EnemyArt.own_action(_body as Enemy, sprite_frames, _body.call(&"art_action"))
			if own != &"":
				_asked = true
				return own
		match (_body as Enemy).state:
			Enemy.State.DEAD:
				return &"death"
			Enemy.State.HURT:
				return &"hurt"
			Enemy.State.STUNNED:
				return &"stunned"
			Enemy.State.WINDUP:
				return &"windup"
			Enemy.State.ATTACK:
				return &"attack"
	return &"walk" if _body.velocity.length() > MOVING_SPEED else &"idle"


## The art variant of `action`: a boss's phase art, the player's combo step art (COMBO_ART), else `action`.
func action_variant(action: StringName) -> StringName:
	# A9: a boss whose body changes with its phase has "<action>_p2", "<action>_p3".
	if _body is Enemy and _body.has_method(&"art_phase"):
		var look: int = int(_body.call(&"art_phase"))
		return StringName("%s_p%d" % [action, look]) if look > 1 else action
	if action != &"attack" or not _body is Player:
		return action
	var attack: Node = _body.get_node_or_null(^"%WeaponPivot")
	var weapon: WeaponData = GameState.get_active_weapon()
	if attack == null or weapon == null or not COMBO_ART.has(weapon.id):
		return action
	if not attack.has_method(&"get_step_index") or int(attack.call(&"get_phase")) == 0:
		return action  # a special, not a combo step
	return StringName("%s%d" % [COMBO_ART[weapon.id], maxi(int(attack.call(&"get_step_index")), 0) + 1])


## First animation that exists for `action` (with `dir`, then without), following FALLBACK.
func resolve(action: StringName, dir: StringName) -> StringName:
	var current: StringName = action
	for i: int in FALLBACK.size() + 1:
		var with_dir: StringName = StringName("%s_%s" % [current, dir])
		if sprite_frames.has_animation(with_dir):
			return with_dir
		if sprite_frames.has_animation(current):
			return current
		if not FALLBACK.has(current):
			break
		current = FALLBACK[current]
	return &""


static func direction_name(facing: Vector2) -> StringName:
	if absf(facing.x) > absf(facing.y):
		return &"side"
	return &"up" if facing.y < 0.0 else &"down"


func _facing_direction(action: StringName) -> Vector2:
	if _body is Enemy and (_body as Enemy).is_dead():
		return (_body as Enemy).get_facing()  # the last scene turns him, not his speed
	if action in [&"attack", &"charge"] and _body is Player:
		var pivot: Node2D = _body.get_node_or_null(^"%WeaponPivot") as Node2D
		if pivot != null:
			return Vector2.RIGHT.rotated(pivot.global_rotation)
	if action in [&"windup", &"attack"] and _body is Enemy:
		var target: Node2D = (_body as Enemy).target
		if target != null and is_instance_valid(target):
			var to_target: Vector2 = _body.global_position.direction_to(target.global_position)
			if to_target != Vector2.ZERO:
				return to_target
	if _body.velocity.length() > MOVING_SPEED:
		return _body.velocity.normalized()
	return _facing


## Seconds a one-shot action must last to match gameplay (0 = play at the art's own speed).
func _action_duration(action: StringName) -> float:
	if _body is Enemy and action == &"windup":
		return (_body as Enemy).get_windup_time()
	if _body is Player and action == &"attack":
		var attack: Node = _body.get_node_or_null(^"%WeaponPivot")
		if attack != null and attack.has_method(&"get_step_duration"):
			return float(attack.call(&"get_step_duration"))
	return 0.0
