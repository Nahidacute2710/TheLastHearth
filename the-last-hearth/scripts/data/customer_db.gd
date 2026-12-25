class_name CustomerDB
extends RefCounted
## Customer id -> resource path (R5: inn lodgers are saved by id). Every file in data/customers/ must
## be listed here (a test checks it).

const CUSTOMER_PATHS: Dictionary[StringName, String] = {
	&"weary_traveler": "res://data/customers/weary_traveler.tres",
	&"old_miner": "res://data/customers/old_miner.tres",
	&"ash_courier": "res://data/customers/ash_courier.tres",
	&"hunter": "res://data/customers/hunter.tres",
	&"worker_harl": "res://data/customers/worker_harl.tres",
	&"worker_wenna": "res://data/customers/worker_wenna.tres",
	&"worker_tam": "res://data/customers/worker_tam.tres",
	&"worker_ilse": "res://data/customers/worker_ilse.tres",
	&"worker_corr": "res://data/customers/worker_corr.tres",
	&"worker_runa": "res://data/customers/worker_runa.tres",
	&"worker_osk": "res://data/customers/worker_osk.tres",
	&"worker_linnet": "res://data/customers/worker_linnet.tres",
	&"worker_edda": "res://data/customers/worker_edda.tres",
	&"worker_joss": "res://data/customers/worker_joss.tres",
	&"worker_pell": "res://data/customers/worker_pell.tres",
	&"worker_anselm": "res://data/customers/worker_anselm.tres",
}


static func get_customer(id: StringName) -> CustomerData:
	if not CUSTOMER_PATHS.has(id):
		return null
	return load(CUSTOMER_PATHS[id]) as CustomerData
