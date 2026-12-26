extends Level
## Tavern main hall graybox. Behaviour comes from Level; tavern-specific logic is added in later milestones.


func _ready() -> void:
	super._ready()
	add_child(TavernDayNight.new())
