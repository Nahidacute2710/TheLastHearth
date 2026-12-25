class_name LampPost
extends Lantern
## D2: a lamp of a fight (the Lamp Snuffer's four, the Mother Wisp's three): lit by hand for free,
## as often as somebody puts it out. Clears the Ash Fog round it while it burns.

const SCENE: String = "res://scenes/enemies/minibosses/lamp_post.tscn"
const LIGHT_RADIUS: float = 96.0

## Seconds a freshly snuffed lamp smokes before it takes a flame again.
var smoke_left: float = 0.0


static func plant(owner_enemy: Enemy, at: Vector2, burning: bool) -> LampPost:
	var post: LampPost = (load(SCENE) as PackedScene).instantiate() as LampPost
	owner_enemy.get_parent().add_child(post)
	post.global_position = at
	post.reset_physics_interpolation()
	if burning:
		post.is_lit = true
		post._refresh()
	post._shine()
	return post


func _ready() -> void:
	super._ready()
	add_to_group(&"lamp_posts")
	lit.connect(_shine)
	snuffed.connect(_shine)


func _exit_tree() -> void:
	is_lit = false
	_shine()


func put_out(smoke: float = 1.2) -> bool:
	if not snuff():
		return false
	smoke_left = smoke
	_interactable.enabled = false
	if Vfx.enabled():
		SkillFx.smoke(get_parent(), global_position + Vector2(0, -22), 10.0)
	return true


func _physics_process(delta: float) -> void:
	if smoke_left > 0.0:
		smoke_left -= delta
		if smoke_left <= 0.0 and not is_lit:
			_interactable.enabled = true


func _on_interacted(_actor: Node2D) -> void:
	light(true)


func _shine() -> void:
	# Not typed AshForest: the forest loads rooms that load this very scene.
	var forest: Node = SceneRouter.get_current_level()
	var fog: AshFog = forest.call(&"get_fog") as AshFog if forest != null and forest.has_method(&"get_fog") else null
	if fog != null:
		fog.set_light(StringName("post_%d" % get_instance_id()), global_position, LIGHT_RADIUS if is_lit else 0.0)
