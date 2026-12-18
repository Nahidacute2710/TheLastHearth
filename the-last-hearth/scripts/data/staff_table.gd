class_name StaffTable
extends Resource
## The three applicants of the Hiring Board (data/staff/staff_table.tres).

@export var staff: Array[StaffData] = []


func get_staff(id: StringName) -> StaffData:
	for each: StaffData in staff:
		if each.id == id:
			return each
	return null


func get_role(role: StaffData.Role) -> StaffData:
	for each: StaffData in staff:
		if each.role == role:
			return each
	return null
