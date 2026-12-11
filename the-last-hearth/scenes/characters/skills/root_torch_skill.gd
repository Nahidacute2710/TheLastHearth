extends SkillAction
## "Đuốc Gốc" (spell slot): plant a torch where Maren stands. For 30 s it clears the Ash Fog in a
## 96 px radius and lights lanterns / burns dry roots within 64 px (also from a distance, e.g. the
## Ash Antler's lanterns, decided 2026-12-11). One torch at a time. Values 🧪 (SKILLS.md §3 #9).

const DURATION: float = 30.0
const LIGHT_RADIUS: float = 96.0
const REACH: float = 64.0

var torch: RootTorch = null


func activate(_direction: Vector2) -> bool:
	if torch != null and is_instance_valid(torch):
		torch.put_out()
	torch = RootTorch.new()
	torch.time_left = DURATION
	torch.light_radius = LIGHT_RADIUS
	torch.reach = REACH
	var level: Node = SceneRouter.get_current_level()
	(level if level != null else get_tree().current_scene).add_child(torch)
	torch.global_position = player.global_position
	torch.reset_physics_interpolation()
	EventBus.sfx_requested.emit(&"root_torch")
	return true
