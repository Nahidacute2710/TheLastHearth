extends RefCounted
## Loaded at runtime by capture_ending.gd (it names game classes).


func run(tree: SceneTree, main: Node, args: Dictionary) -> void:
	TranslationServer.set_locale(args["lang"])
	RenderingServer.render_loop_enabled = false
	for i: int in int(args["saved"]):
		var worker: WorkerData = WorkerDb.get_worker(WorkerDb.IDS[i])
		GameState.world.set_flag(worker.saved_flag())
		GameState.world.set_flag(worker.thanked_flag())
	GameState.day = int(args["day"])
	SaveManager.settings.show_hints = false
	var step: int = int(args["step"])
	if step <= 6:
		Ending.begin()
	if step > 6:
		await _breath(tree, step - 6)
	elif step == 0:
		Ending.finish()
		SceneRouter.go_to(SceneRouter.TAVERN, &"cellar_door")
	else:
		Ending.advance(step)
		EventBus.ending_requested.emit()
	var times: Array = Array((args["at"] as String).split(",")).map(func(t: String) -> float: return float(t))
	var frames: int = 0
	var last: float = times.max()
	while frames / 60.0 < last + 0.1:
		await tree.process_frame
		frames += 1
		if step == 0 and frames == 70:
			(SceneRouter.get_current_level().get_player() as Node2D).global_position = Vector2(620, 170)
		if step == 0 and frames == 110:
			(SceneRouter.get_current_level().find_child("TavernAfter", true, false) as TavernAfter).speak()
		var take: bool = frames % 4 == 0 if args["film"] == "1" else times.any(func(t: float) -> bool: return roundi(t * 60.0) == frames)
		# Only the frames that are kept are drawn: the software renderer is slow.
		RenderingServer.render_loop_enabled = take
		if take:
			await RenderingServer.frame_post_draw
			var image: Image = tree.root.get_texture().get_image()
			if args["film"] == "1":
				image.save_jpg("%s/%05d.jpg" % [args["out"], frames], 0.92)
			else:
				image.save_png("%s/step%d_%05.1f.png" % [args["out"], step, frames / 60.0])
	print("done ", args["out"])
	tree.quit()


## step 7, 8, 9: phase 1, 2, 3 of the last fight; Maren stands still and cannot be hurt.
func _breath(tree: SceneTree, phase: int) -> void:
	for id: StringName in [&"ash_step", &"coal_blast", &"fire_eye"]:
		GameState.unlock_skill(id)
	MineTravel.next_cellar_floor = MineTravel.CELLAR_FLOORS
	SceneRouter.go_to(SceneRouter.CELLAR, &"entrance")
	for i: int in 70:
		await tree.process_frame
	var boss: TheBreath = (SceneRouter.get_current_level() as HearthCellar).boss as TheBreath
	var maren: Player = SceneRouter.get_current_level().get_player() as Player
	maren.set_god_mode(true)
	maren.global_position = boss.global_position + Vector2(-34, 74)
	maren.reset_physics_interpolation()
	for i: int in 240:
		await tree.process_frame
	var health: HealthComponent = boss.get_health()
	var ratio: float = [1.0, 0.55, 0.03][phase - 1]
	for i: int in 1200:
		if boss.phase >= phase and not boss.is_transitioning():
			break
		if not boss.is_transitioning() and health.current_health > health.max_health * ratio:
			health.take_damage(int(health.current_health - health.max_health * ratio))
		await tree.process_frame
