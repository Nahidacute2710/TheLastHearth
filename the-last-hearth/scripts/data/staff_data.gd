class_name StaffData
extends Resource
## One applicant on the Hiring Board (Lô Nhân Viên, GAMEPLAY_SYSTEMS §4.5). Hired once for
## `hire_cost`, then paid `wage` every morning. Unpaid (not enough gold) = a day off: no work.

enum Role { COOK, SERVER, PORTER }

@export var id: StringName = &""
@export var role: Role = Role.COOK
@export var name_key: StringName = &""
@export var role_key: StringName = &""
## What the job does, shown on the board (translation key, may use %d for the numbers below).
@export var effect_key: StringName = &""
## The applicant's one-line introduction on the board.
@export var intro_key: StringName = &""
@export var hire_cost: int = 60
@export var wage: int = 15
## Placeholder colour of the NPC until VS-B.
@export var color: Color = Color(0.8, 0.6, 0.4)

@export_group("Cook")
## Dishes cooked each morning from the stash ingredients 🧪.
@export var cook_per_day: int = 0
## Stove cook time multiplier while the cook works in the kitchen 🧪.
@export var cook_time_factor: float = 1.0
## Recipes the cook may make (only the ones Maren knows are used).
@export var recipes: Array[RecipeData] = []

@export_group("Server")
## Seconds between two dishes carried to the tables 🧪.
@export var serve_interval: float = 0.0
## Extra gold a customer leaves when the server brings the dish 🧪.
@export var tip: int = 0

@export_group("Porter")
## Brought every morning into the stash.
@export var deliveries: Array[RecipeIngredient] = []
## Brought every morning once the Ash Forest is open.
@export var forest_deliveries: Array[RecipeIngredient] = []
