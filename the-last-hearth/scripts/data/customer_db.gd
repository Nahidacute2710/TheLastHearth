class_name CustomerDB
extends RefCounted
## Customer id -> resource path (R5: inn lodgers are saved by id). Every file in data/customers/ must
## be listed here (a test checks it).

const CUSTOMER_PATHS: Dictionary[StringName, String] = {
	&"weary_traveler": "res://data/customers/weary_traveler.tres",
	&"old_miner": "res://data/customers/old_miner.tres",
	&"ash_courier": "res://data/customers/ash_courier.tres",
	&"hunter": "res://data/customers/hunter.tres",
}


static func get_customer(id: StringName) -> CustomerData:
	if not CUSTOMER_PATHS.has(id):
		return null
	return load(CUSTOMER_PATHS[id]) as CustomerData
