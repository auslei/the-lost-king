extends Cutscene
## First talk with a Hollowmere villager (text: StoryText.ELDER_FIRST).


func _init() -> void:
	once_flag = "met_elder"
	repeat = StoryText.ELDER_REPEAT


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.ELDER_FIRST)
