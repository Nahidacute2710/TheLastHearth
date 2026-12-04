class_name DialogueLine
extends Resource
## One line of a DialogueData (S1). Speaker and text are translation keys; `{name}` placeholders in
## the text are filled from the dialogue's format args (String.format).

## Speaker name (translation key); empty = narration, no name shown.
@export var speaker_key: StringName = &""
@export var text_key: StringName = &""
## Answers shown once the text is complete. None = click to continue.
@export var choices: Array[DialogueChoice] = []
## Without choices: index of the next line; -1 = the next one in the list; -2 = end here.
@export var next: int = -1
## Story flag set in GameState when this line is shown (empty = none).
@export var set_flag: StringName = &""
