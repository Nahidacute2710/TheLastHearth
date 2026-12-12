class_name StoryEntryData
extends Resource
## One page of the Memory Book (C4.3, STORY_BIBLE §5.6): a story item found in the dungeon. `id` is
## the world flag set when it is picked up; the book shows only found pages.

enum Section { MEMORY, DOCUMENT, RELIC }

@export var id: StringName = &""
@export var section: Section = Section.DOCUMENT
@export var title_key: StringName = &""
@export var body_key: StringName = &""
