class_name DialogueChoice
extends Resource
## One answer the player can pick at the end of a DialogueLine (S1).

## Button text (translation key; `{name}` placeholders come from the dialogue's format args).
@export var text_key: StringName = &""
## Passed to the requester's callback when picked (e.g. &"serve"); empty = nothing to do.
@export var action: StringName = &""
## Line index shown next; -1 ends the dialogue.
@export var next: int = -1
## Story flag set in GameState when picked (empty = none).
@export var set_flag: StringName = &""
## Shown only when this story flag is set (empty = always).
@export var requires_flag: StringName = &""
## Hidden once this story flag is set (empty = never), e.g. a question asked only once.
@export var hidden_by_flag: StringName = &""
