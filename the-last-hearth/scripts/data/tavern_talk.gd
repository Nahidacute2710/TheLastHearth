class_name TavernTalk
extends Resource
## D3: a few lines two people say to each other in the tavern, overheard by Maren.

@export var id: StringName = &""
## The two who talk: ids of relit people (WorkerDb), &"maeve", &"dorrin" or &"halden".
@export var who: Array[StringName] = []
## Text keys, first speaker first, then in turns.
@export var lines: Array[StringName] = []
