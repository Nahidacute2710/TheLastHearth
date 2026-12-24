class_name ScreenInsets
extends RefCounted
## A9: how much of the 640×360 view the top bars (boss bar, hint banner) and the bottom band
## (Maren's thoughts) cover right now. The camera and the world texts keep figures out of there.
## A Control joins by group: TOP or BOTTOM; it only counts while visible.

const TOP: StringName = &"screen_inset_top"
const BOTTOM: StringName = &"screen_inset_bottom"


## Lowest edge of the top bars in screen px (0 when none shows).
static func top(tree: SceneTree) -> float:
	var edge: float = 0.0
	for node: Node in tree.get_nodes_in_group(TOP):
		var control: Control = node as Control
		if control != null and control.is_visible_in_tree():
			edge = maxf(edge, control.get_global_rect().end.y)
	return edge


## Height covered at the bottom of the screen in px (0 when nothing shows).
static func bottom(tree: SceneTree) -> float:
	var covered: float = 0.0
	for node: Node in tree.get_nodes_in_group(BOTTOM):
		var control: Control = node as Control
		if control != null and control.is_visible_in_tree():
			covered = maxf(covered, control.get_viewport_rect().size.y - control.get_global_rect().position.y)
	return covered
