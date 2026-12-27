extends Node
## S5: counts real play time into GameState.play_time while a level is loaded (tavern or mine),
## including panels and dialogue, but not the main menu, the pause menu or what it opens
## (settings, achievements).
## Runs while the tree is paused.

var _achievements: Control = null

@onready var _pause_menu: Control = %PauseMenu
@onready var _settings_menu: Control = %SettingsMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if _achievements == null:  # built by Main in code
		_achievements = get_parent().get_node_or_null(^"UILayer/AchievementsPanel") as Control
	if SceneRouter.current_level_id == &"" or _pause_menu.visible or _settings_menu.visible or (_achievements != null and _achievements.visible):
		return
	GameState.play_time += delta
