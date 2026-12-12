class_name BlessingData
extends Resource
## One "Lời Thì Thầm của Lửa" (C4.2, docs/redesign/BLESSINGS.md): a run-only boon chosen at a
## floor altar. Instances in data/blessings/, listed in blessing_table.tres. The effect itself lives
## in RunModifiers (by id); this only describes it and says when it joins the pool.

enum Rarity { COMMON, RARE }

@export var id: StringName = &""
@export var name_key: StringName = &""
## The whisper line of the fire (flavour).
@export var whisper_key: StringName = &""
## The plain effect line.
@export var description_key: StringName = &""
@export var rarity: Rarity = Rarity.COMMON
## Weapon or skill ids it suits: drawn twice as often while carried / slotted.
@export var tags: Array[StringName] = []
## When it joins the pool: "" from the start, or "owns:<weapon>", "skill:<id>", "flag:<world flag>",
## "slot:move" (any movement skill), "spells:<n>" (n spell skills), "boss:foreman".
@export var unlock: String = ""
