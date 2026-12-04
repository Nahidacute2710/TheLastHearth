extends "res://tests/test_case.gd"

const HATCH_POS: Vector2 = Vector2(688, 418)
const HALL_CENTER: Vector2 = Vector2(384, 240)


func test_prompt_shows_near_hatch_and_hides_away() -> void:
	await start_main()
	var prompt: Label = main.find_child("InteractionPrompt", true, false) as Label
	check(prompt != null, "prompt exists")
	check(not prompt.visible, "prompt hidden at start")
	player().global_position = HATCH_POS
	await wait_physics(5)
	await tree.process_frame
	check(prompt.visible, "prompt visible near hatch")
	check_eq(prompt.text, "[E] Go down to the mine", "prompt text")
	player().global_position = HALL_CENTER
	await wait_physics(5)
	await tree.process_frame
	check(not prompt.visible, "prompt hidden away from hatch")


## BUG-002 rule: the focused interactable is freed while the player stands next to it.
func test_focused_interactable_freed_in_the_middle() -> void:
	await start_main()
	var traveler: Node2D = level().find_child("WearyTraveler", true, false)
	player().global_position = Vector2(430, 340)
	await wait_physics(5)
	var interactor: Node = player().find_child("Interactor", true, false)
	check(interactor.call("get_focused") == traveler.get_node("Interactable"), "traveler focused")
	traveler.free()
	await wait_physics(5)
	check(interactor.call("get_focused") == null, "focus cleared after the free")
	await tap(&"interact")
	await wait_physics(2)
