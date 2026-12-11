extends SkillAction
## "Nổ Than" (spell slot): throw a lump of coal that bursts (radius 28, 3 damage) and breaks cracked
## walls. Values 🧪 (SKILLS.md §3 #7).

const SPEED: float = 160.0
const RANGE: float = 96.0
const RADIUS: float = 28.0
const DAMAGE: int = 3

var last_bomb: CoalBomb = null


func activate(direction: Vector2) -> bool:
	var bomb: CoalBomb = CoalBomb.new()
	bomb.speed = SPEED
	bomb.distance_left = RANGE
	bomb.blast_radius = RADIUS
	bomb.damage = DAMAGE
	bomb.source = player
	var level: Node = SceneRouter.get_current_level()
	(level if level != null else get_tree().current_scene).add_child(bomb)
	bomb.launch(player.global_position + Vector2(0, -8), direction)
	last_bomb = bomb
	EventBus.sfx_requested.emit(&"knife_throw")
	return true
