class_name Quest
extends Resource
## One quest's texts and steps: a .tres file in data/quests/ that you open and edit in
## the Inspector. How far you are is not kept here: see Quests.

## Unique name used by the save file. Never change one.
@export var id := ""
@export var title := ""
## Who gives it (shown in the quest log). Empty = it starts by itself.
@export var giver := ""
## A quest that starts by itself does so once this story flag is set.
@export var starts_with_flag := ""
## The flag that says you have met the giver. For saves from before quests existed: if
## you had met them and the steps are finished, the quest counts as done.
@export var met_flag := ""
## What to do, in order.
@export var steps: Array[QuestStep] = []
