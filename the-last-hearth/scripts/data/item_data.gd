class_name ItemData
extends Resource
## Definition of an item. Instances live in data/items/ and are referenced by id.

@export var id: StringName = &""
@export var name_key: StringName = &""
@export var icon: Texture2D
@export var max_stack: int = 99
@export var sell_price: int = 0
## Quest items survive death (kept in the bag).
@export var is_quest_item: bool = false
## R3: only offered (weapon rack, forge) once this map board area is unlocked (&"" = always).
@export var requires_area: StringName = &""
## Pickup "ting" (P1). &"" = the default: pickup_quest for quest items, else pickup.
@export var pickup_sfx: StringName = &""

## D2.1: false = only Maren eats it; no customer is offered it and nobody pays for it.
@export var for_guests: bool = true

@export_group("Food buff (next dungeon run)")
## Eating it in the tavern gives this much extra max health for the next dungeon run.
@export var buff_max_health: int = 0
## Extra weapon damage (normal and charged swings) for the next run (L5).
@export var buff_damage: int = 0
## Extra move speed in percent for the next run (L5).
@export var buff_speed_percent: int = 0
## Dodge cooldown shorter by this percent for the next run (L5).
@export var buff_dodge_cooldown_percent: int = 0
## Heals 1 health every this many seconds in the mine during the next run (0 = no healing) (L5).
@export var buff_regen_interval: float = 0.0
## Clearer sight in the Ash Fog: radius bonus in px for the next run (R3).
@export var buff_fog_vision: float = 0.0
## Blasts (Ash Wisp) deal this much less damage, at least 1, during the next run (R3).
@export var buff_blast_resist: int = 0
## Heals 1 health for every this many enemies killed during the next run (R4; 0 = none).
@export var buff_heal_on_kill: int = 0
## Everything Maren does cracks the Hollow this many percent more during the next run (D3).
@export var buff_crack_percent: int = 0


## True when eating it gives a buff.
func is_food() -> bool:
	return buff_max_health > 0 or buff_damage > 0 or buff_speed_percent > 0 \
		or buff_dodge_cooldown_percent > 0 or buff_regen_interval > 0.0 or buff_fog_vision > 0.0 \
		or buff_blast_resist > 0 or buff_heal_on_kill > 0 or buff_crack_percent > 0


## The buff in words, for example "+2 max health" (translated, parts joined by ", ").
func get_buff_text() -> String:
	var parts: PackedStringArray = []
	if buff_max_health > 0:
		parts.append(TranslationServer.translate(&"BUFF_MAX_HEALTH") % buff_max_health)
	if buff_damage > 0:
		parts.append(TranslationServer.translate(&"BUFF_DAMAGE") % buff_damage)
	if buff_speed_percent > 0:
		parts.append(TranslationServer.translate(&"BUFF_SPEED") % buff_speed_percent)
	if buff_dodge_cooldown_percent > 0:
		parts.append(TranslationServer.translate(&"BUFF_DODGE") % buff_dodge_cooldown_percent)
	if buff_regen_interval > 0.0:
		parts.append(TranslationServer.translate(&"BUFF_REGEN") % roundi(buff_regen_interval))
	if buff_fog_vision > 0.0:
		parts.append(TranslationServer.translate(&"BUFF_FOG_VISION") % roundi(buff_fog_vision / 16.0))
	if buff_blast_resist > 0:
		parts.append(TranslationServer.translate(&"BUFF_BLAST_RESIST") % buff_blast_resist)
	if buff_heal_on_kill > 0:
		parts.append(TranslationServer.translate(&"BUFF_HEAL_ON_KILL") % buff_heal_on_kill)
	if buff_crack_percent > 0:
		parts.append(TranslationServer.translate(&"BUFF_CRACK") % buff_crack_percent)
	return ", ".join(parts)


## The sound played when this item is picked up from the ground.
func get_pickup_sfx() -> StringName:
	if pickup_sfx != &"":
		return pickup_sfx
	return &"pickup_quest" if is_quest_item else &"pickup"
