class_name SkillData
extends Resource
## One "Tàn Lửa" skill (C1, docs/redesign/SKILLS.md). Instances in data/skills/, listed in SkillDB.
## Saves store the id only.

## What a skill is for. D1: only used to group and sort them; any skill goes in any slot.
enum Kind { MOVE, COMBAT, SPELL }

@export var id: StringName = &""
@export var kind: Kind = Kind.MOVE
## D1: not a slot skill but an upgrade of something Maren always has (Fire Parry -> her guard).
@export var passive: bool = false
@export var name_key: StringName = &""
@export var description_key: StringName = &""
## C4.3: one line of the old fire-keeper's memory this Ember carries (STORY_BIBLE §5.3).
@export var memory_key: StringName = &""
## Warmth spent on use 🧪.
@export var warmth_cost: int = 20
## Seconds before it can be used again 🧪.
@export var cooldown: float = 2.0
## Script of the action node the player runs (extends SkillAction).
@export_file("*.gd") var action_script: String = ""
## Placeholder icon colour on the HUD and the altar until VS-B art.
@export var icon_color: Color = Color(1.0, 0.6, 0.2)
