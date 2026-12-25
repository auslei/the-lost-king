class_name QuestTalk
extends Cutscene
## An Npc gives his quest (text: StoryText.QUEST_OFFER), or thanks you if you already did
## it (QUEST_THANKS). If you have never met, his first talk comes before it, as one conversation.

var _quest: String
var _first: Cutscene


## `first` = his first conversation, or null if it was already played.
func _init(quest: String, first: Cutscene) -> void:
	_quest = quest
	_first = first
	if first:
		once_flag = first.once_flag


func play(d: CutsceneDirector) -> void:
	if _first:
		await _first.play(d)
	var texts := StoryText.QUEST_THANKS if Quests.is_owed_thanks(_quest) else StoryText.QUEST_OFFER
	await StoryText.say_all(d, texts[_quest])
	Quests.give(_quest)
