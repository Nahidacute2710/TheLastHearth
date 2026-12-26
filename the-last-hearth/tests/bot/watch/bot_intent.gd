extends RefCounted
## D3: one short Vietnamese line saying what the bot is about to do, read from its own state. A tool
## for the developer: not translated. Loaded at run time (it names game classes).

const TASKS: Dictionary = {
	&"rack": "lấy vũ khí ở giá", &"buy": "lấy vũ khí ở giá", &"equip": "đổi vũ khí", &"kindle": "nuôi Ngọn Lửa Gốc",
	&"forge": "rèn vũ khí", &"cook": "nấu ăn", &"wait_cook": "đợi nồi chín", &"serve": "mời khách",
	&"eat": "ăn trước khi đi", &"pack": "gói hộp cơm", &"map": "chọn đường trên bản đồ", &"hatch": "xuống Mỏ",
	&"hire": "tuyển người", &"breakfast": "dọn bữa sáng cho khách trọ",
}
const HANDS: Dictionary = {
	"parry": "PHẢN ĐÒN!", "guard": "giơ vũ khí đỡ", "dodge": "lăn né", "relight": "thắp lại một người",
	"skill": "dùng kỹ năng", "lunch": "ăn hộp cơm", "feint": "bị đòn giả lừa",
}
const HAND_TIME: float = 0.9

var _counts: Dictionary = {}
var _hand: String = ""
var _hand_left: float = 0.0


## What the hands just did (the reflex counts it), shown a moment before the plan comes back.
func hands(reflex: RefCounted, delta: float) -> String:
	_hand_left -= delta
	if reflex != null:
		var now: Dictionary = reflex.get(&"counts")
		for what: String in now:
			if int(now[what]) > int(_counts.get(what, 0)) and HANDS.has(what):
				_hand = HANDS[what]
				_hand_left = HAND_TIME
		_counts = now.duplicate()
	return _hand if _hand_left > 0.0 else ""


## The playtest bot (bot_player.gd).
func of_player(bot: Node, delta: float) -> String:
	var fight: RefCounted = bot.get(&"_tactics")
	var reflex: RefCounted = fight.get(&"reflex") if fight != null else null
	var hand: String = hands(reflex, delta)
	if hand != "":
		return hand
	if SceneRouter.current_level_id == &"":
		return "ở menu chính"
	if SceneRouter.current_level_id == SceneRouter.TAVERN:
		var task: Dictionary = bot.get(&"_task")
		if task.is_empty():
			return "đọc và nghĩ xem làm gì tiếp"
		return String(TASKS.get(task["kind"], String(task["kind"])))
	var level: Node = SceneRouter.get_current_level()
	if level == null:
		return "đang đi"
	if bool(bot.get(&"_in_arena")):
		return "đánh trùm: " + _boss_plan(level.get(&"boss"))
	var goal: Dictionary = bot.get(&"_goal")
	match goal.get("kind", &""):
		&"fight":
			return "đánh %s" % _name_of(goal.get("node"))
		&"mine":
			return "đập vỉa than" if is_instance_valid(goal.get("node")) and goal.get("node") is OreVein else "khai thác"
		&"use":
			var thing: Variant = goal.get("interactable")
			return "tới dùng: %s" % (_thing_name(thing) if is_instance_valid(thing) else "đồ vật")
		&"exit":
			return "quay về quán (máu %d)" % _health(level)
		&"walk":
			var node: Variant = goal.get("node")
			return "nhặt đồ rơi" if node != null and is_instance_valid(node) else "sang phòng chưa tới"
	return "nhìn quanh"


## The boss bot (mini_boss_fighter.gd).
func of_fighter(fighter: Node, delta: float) -> String:
	var fight: RefCounted = fighter.get(&"_tactics")
	var hand: String = hands(fight.get(&"reflex") if fight != null else null, delta)
	if hand != "":
		return hand
	if not bool(fighter.get(&"_in_fight")):
		return "đi tới chỗ đánh"
	return _boss_plan(fighter.get(&"_boss"))


func _boss_plan(boss: Variant) -> String:
	if boss == null or not is_instance_valid(boss):
		return "đợi"
	var enemy: Enemy = boss as Enemy
	if enemy.kneeling:
		return "tới thắp lại"
	if enemy.is_dead():
		return "xong"
	if enemy.is_stunned():
		return "%s đang hở: đánh dồn" % _name_of(enemy)
	if enemy.state == Enemy.State.WINDUP:
		var move: String = String(enemy.moves.current.id) if enemy.moves != null and enemy.moves.current != null else "đòn"
		return "canh chiêu \"%s\" của %s" % [move, _name_of(enemy)]
	return "áp sát %s" % _name_of(enemy)


func _name_of(thing: Variant) -> String:
	if thing == null or not is_instance_valid(thing):
		return "mục tiêu"
	if thing is Enemy and (thing as Enemy).data != null:
		return tr((thing as Enemy).data.name_key)
	return String((thing as Node).name)


func _thing_name(thing: Variant) -> String:
	var prompt: Variant = (thing as Node).get(&"prompt_key")
	return tr(prompt) if prompt is StringName and prompt != &"" else String((thing as Node).get_parent().name)


func _health(level: Node) -> int:
	var player: Player = level.call(&"get_player") as Player
	return player.get_health().current_health if player != null else 0
