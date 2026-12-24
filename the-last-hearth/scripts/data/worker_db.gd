class_name WorkerDb
extends RefCounted
## The five named workers, in Shift Log order. Every file in data/workers/ must be listed here.

const IDS: Array[StringName] = [&"harl", &"wenna", &"tam", &"ilse", &"corr"]


static func all() -> Array[WorkerData]:
	var result: Array[WorkerData] = []
	for id: StringName in IDS:
		result.append(get_worker(id))
	return result


static func get_worker(id: StringName) -> WorkerData:
	return load("res://data/workers/%s.tres" % id) as WorkerData


static func is_saved(id: StringName) -> bool:
	return GameState.world.has(StringName("worker_%s" % id))


static func saved() -> Array[WorkerData]:
	var result: Array[WorkerData] = []
	for id: StringName in IDS:
		if is_saved(id):
			result.append(get_worker(id))
	return result


## Who comes to the tavern today: someone who has not said thank you yet, else one after the other.
static func guest_of(day: int) -> WorkerData:
	var home: Array[WorkerData] = saved()
	if home.is_empty():
		return null
	for worker: WorkerData in home:
		if not GameState.world.has(worker.thanked_flag()):
			return worker
	return home[day % home.size()]
