class_name Quests
## Every quest, and how far you are with each. Nothing is counted here: a quest's state is
## worked out from GameState's flags and beaten bosses, so the two can never disagree and
## old saves just work. Two flags belong to quests:
##   quest:<id>       you were given it
##   quest:<id>:done  there was nothing left to do when you got it (the boss was already beaten)
##
## `static` means you call these without making an object: Quests.state("beast_below").
## A new quest = a new .tres in data/quests/, listed here. For a giver, set the Npc's `quest`
## and add his lines to StoryText.QUEST_OFFER (and QUEST_THANKS).

## In story order: the quest log lists them this way.
const ALL: Array[Quest] = [
	preload("res://data/quests/where_am_i.tres"),
	preload("res://data/quests/silence_the_bell.tres"),
	preload("res://data/quests/beast_below.tres"),
	preload("res://data/quests/stolen_wife.tres"),
	preload("res://data/quests/find_the_king.tres"),
]


## The quest's data file, or null if there is no such quest.
static func find(id: String) -> Quest:
	for q in ALL:
		if q.id == id:
			return q
	return null


## "unknown" (not given yet), "active" or "done".
static func state(id: String) -> String:
	var q := find(id)
	if q == null:
		return "unknown"
	if GameState.has_flag("quest:%s:done" % id):
		return "done"
	var finished_steps := _step(q) == null
	if _given(q):
		return "done" if finished_steps else "active"
	return "done" if finished_steps and GameState.has_flag(q.met_flag) else "unknown"


## Its giver still has this quest to offer (he wears a `!`).
static func is_waiting(id: String) -> bool:
	var q := find(id)
	return q != null and state(id) == "unknown" and _step(q) != null


## You did it before he could ask: the giver owes you a thank-you.
static func is_owed_thanks(id: String) -> bool:
	var q := find(id)
	return q != null and _step(q) == null and not _given(q) and not GameState.has_flag("quest:%s:done" % id)


## Hands you a quest, follows it and saves. If its steps are already finished it is
## recorded as done instead, so it can never get stuck in the open list.
static func give(id: String) -> void:
	if is_owed_thanks(id):
		GameState.set_flag("quest:%s:done" % id)
	elif is_waiting(id):
		GameState.set_flag("quest:" + id)
		GameState.followed_quest = id
	else:
		return
	GameState.changed.emit()
	GameState.save()


## Makes an active quest the one the map points to.
static func follow(id: String) -> void:
	if state(id) != "active":
		return
	GameState.followed_quest = id
	GameState.changed.emit()
	GameState.save()


## The quest the map points to ("" = none). When the chosen one is finished, the first
## open one takes over.
static func followed() -> String:
	if state(GameState.followed_quest) == "active":
		return GameState.followed_quest
	var open := active()
	return "" if open.is_empty() else open[0]


static func active() -> Array[String]:
	return _with_state("active")


static func finished() -> Array[String]:
	return _with_state("done")


## What to do next ("" if the quest is not active).
static func step_text(id: String) -> String:
	return _step(find(id)).text if state(id) == "active" else ""


## The name of the Marker2D under the level's `Markers` to go to next ("" if not active).
static func goal_marker(id: String) -> String:
	return _step(find(id)).marker if state(id) == "active" else ""


static func _with_state(wanted: String) -> Array[String]:
	var out: Array[String] = []
	for q in ALL:
		if state(q.id) == wanted:
			out.append(q.id)
	return out


static func _given(q: Quest) -> bool:
	return GameState.has_flag("quest:" + q.id) or GameState.has_flag(q.starts_with_flag)


## The first step still to do (null = all finished).
static func _step(q: Quest) -> QuestStep:
	for s in q.steps:
		if not s.is_done():
			return s
	return null
