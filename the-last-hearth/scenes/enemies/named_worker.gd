class_name NamedWorker
extends Node2D
## Makes a Hollow one of the five named workers (D1): their look, their numbers, their name over
## the head, and what happens when Maren relights them. Child of the Enemy; make() builds both.

const NAME_RANGE: float = 110.0
const NAME_COLOR: Color = Color(0.72, 0.88, 1.0)
const FONT: Font = preload("res://resources/ui/fnt_hud.tres")

var worker: WorkerData = null
var enemy: Enemy = null


static func make(of: WorkerData) -> Enemy:
	var body: Enemy = of.scene.instantiate() as Enemy
	var stats: EnemyData = body.data.duplicate() as EnemyData
	stats.name_key = of.name_key
	stats.max_health = of.max_health
	stats.crack_capacity = of.crack_capacity
	stats.move_speed *= of.speed_factor
	stats.detection_radius = minf(stats.detection_radius, 84.0)
	stats.memory_lines = [of.memory_key]
	body.data = stats
	body.name = "Worker_%s" % of.id
	(body.get_node("%Sprite") as Sprite2D).set_meta(ArtSwapper.META_FRAMES, of.hollow_frames)
	var tag: NamedWorker = NamedWorker.new()
	tag.name = "NamedWorker"
	tag.worker = of
	tag.enemy = body
	body.add_child(tag)
	return body


func _ready() -> void:
	add_to_group(&"named_workers")
	Vfx.make_unshaded(self)
	z_as_relative = false
	z_index = Vfx.Z_WARNING
	enemy.freed.connect(_on_freed)


func _on_freed() -> void:
	GameState.world.set_flag(worker.saved_flag())
	EventBus.toast_requested.emit(tr(&"TOAST_WORKER_SAVED") % tr(worker.name_key))
	EventBus.sfx_requested.emit(&"hearth_kindle")
	EventBus.autosave_requested.emit()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var who: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	if who == null or enemy.is_dead() or enemy.is_shattered() or who.global_position.distance_to(global_position) > NAME_RANGE:
		return
	var text: String = tr(worker.name_key)
	var width: float = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10).x
	var at: Vector2 = Vector2(roundf(-width * 0.5), -enemy.get_head_height() - 8.0)
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, 4, Color(0.05, 0.06, 0.1, 0.9))
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, NAME_COLOR)
