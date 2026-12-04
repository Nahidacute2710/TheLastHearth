class_name DialogueData
extends Resource
## A dialogue (S1): lines shown one by one in the DialogueBox, starting at line 0.
## Instances in data/dialogue/. Text is in localization/translations.csv; drafts in STORY_BIBLE.md.

@export var id: StringName = &""
@export var lines: Array[DialogueLine] = []
