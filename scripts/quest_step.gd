class_name QuestStep
extends Resource
## One step of a Quest: what to do, where, and what finishes it.

## Shown in the quest log.
@export_multiline var text := ""
## The Marker2D under the level's `Markers` that the map points to.
@export var marker := ""
## Finished when the boss with this boss_id is beaten...
@export var boss := ""
## ...or when this story flag is set. Both empty = never finished (yet).
@export var flag := ""


func is_done() -> bool:
	if boss != "":
		return boss in GameState.defeated_bosses
	return flag != "" and GameState.has_flag(flag)
