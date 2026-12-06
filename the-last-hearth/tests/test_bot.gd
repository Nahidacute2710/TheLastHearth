extends "res://tests/test_case.gd"
## B1: the playtest bot's hands (tests/bot/bot_input.gd) and the one game change it needed: the
## player aims at the last pointer position the input events reported (headless windows never move
## the OS mouse, and a real mouse sends the same events).

const BotInput: GDScript = preload("res://tests/bot/bot_input.gd")
const BotPlayer: GDScript = preload("res://tests/bot/bot_player.gd")

var _old_size: Vector2i = Vector2i.ZERO


func before_each() -> void:
	super.before_each()
	_old_size = tree.root.size
	tree.root.size = Vector2i(1280, 720)


func after_each() -> void:
	tree.root.size = _old_size
	await super.after_each()


func test_aim_follows_pointer_events() -> void:
	await start_main()
	var body: CharacterBody2D = player()
	var target: Vector2 = body.global_position + Vector2(40, -25)
	var hands: RefCounted = BotInput.new(tree)
	hands.call("point_world", target)
	await tree.process_frame
	var aim: Vector2 = body.call("get_aim_position")
	check(aim.distance_to(target) < 1.0, "aim follows the pointer event (aim %s, wanted %s)" % [aim, target])


func test_tap_releases_on_the_next_tick() -> void:
	await start_main()
	var hands: RefCounted = BotInput.new(tree)
	hands.call("tap", &"dodge")
	Input.flush_buffered_events()
	check(Input.is_action_pressed(&"dodge"), "tap presses the action")
	hands.call("tick")
	Input.flush_buffered_events()
	check(not Input.is_action_pressed(&"dodge"), "the next tick releases it")
	check_eq(hands.get("sent"), 2, "two input events sent")


func test_move_holds_eight_way_keys() -> void:
	await start_main()
	var hands: RefCounted = BotInput.new(tree)
	hands.call("move", Vector2(1, -1))
	Input.flush_buffered_events()
	check(Input.is_action_pressed(&"movement_right") and Input.is_action_pressed(&"movement_up"), "diagonal holds two keys")
	hands.call("move", Vector2.LEFT)
	Input.flush_buffered_events()
	check(Input.is_action_pressed(&"movement_left") and not Input.is_action_pressed(&"movement_right") and not Input.is_action_pressed(&"movement_up"), "new direction swaps keys")
	hands.call("stop")
	Input.flush_buffered_events()
	check(not Input.is_action_pressed(&"movement_left"), "stop releases everything")


## The bot gets from the main menu into the intro by clicking New Game, like a player.
func test_bot_clicks_new_game_from_the_menu() -> void:
	await boot_to_menu()
	var bot: Node = BotPlayer.new()
	tree.root.add_child(bot)
	bot.call("setup", main, &"good", 1, false)
	await wait(1.5)
	var box: Node = dialogue_box()
	check(box != null and box.call("is_open"), "the intro dialogue opened after the bot clicked New Game")
	check_eq(box.call("get_dialogue_id") if box != null else &"", &"intro", "it is the intro")
	bot.queue_free()
