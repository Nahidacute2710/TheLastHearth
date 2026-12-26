class_name WorkerDb
extends RefCounted
## The named people to be relit: five miners in Shift Log order, the three Forest keepers (D2), the four of Vael (D3). Every file in data/workers/ must be listed here.

const IDS: Array[StringName] = [&"harl", &"wenna", &"tam", &"ilse", &"corr", &"runa", &"osk", &"linnet",
	&"edda", &"joss", &"pell", &"anselm"]

## Kept once read: some callers ask every frame, and a file nobody holds is read from disk again.
static var _known: Dictionary[StringName, WorkerData] = {}


static func all() -> Array[WorkerData]:
	var result: Array[WorkerData] = []
	for id: StringName in IDS:
		result.append(get_worker(id))
	return result


## The map board area each `WorkerData.area` belongs to.
const AREAS: Dictionary[StringName, StringName] = {&"mine": &"", &"forest": &"ash_forest", &"ruins": &"ashen_ruins"}


## Whose place on the Name Wall is shown: someone of a later area only once the road there is open.
static func on_the_wall() -> Array[WorkerData]:
	return all().filter(func(worker: WorkerData) -> bool:
		return is_saved(worker.id) or GameState.is_area_id_unlocked(AREAS[worker.area]))


static func get_worker(id: StringName) -> WorkerData:
	if not _known.has(id):
		_known[id] = load("res://data/workers/%s.tres" % id) as WorkerData
	return _known[id]


static func is_saved(id: StringName) -> bool:
	return GameState.world.has(StringName("worker_%s" % id))


static func saved() -> Array[WorkerData]:
	var result: Array[WorkerData] = []
	for id: StringName in IDS:
		if is_saved(id):
			result.append(get_worker(id))
	return result


static func saved_count() -> int:
	return IDS.filter(is_saved).size()


## Who comes to the tavern today: someone who has not said thank you yet, else one after the other.
static func guest_of(day: int) -> WorkerData:
	var home: Array[WorkerData] = saved()
	if home.is_empty():
		return null
	for worker: WorkerData in home:
		if not GameState.world.has(worker.thanked_flag()):
			return worker
	return home[day % home.size()]
