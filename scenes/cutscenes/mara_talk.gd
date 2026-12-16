extends Cutscene
## First talk with a Hollowmere villager (text: StoryText.MARA_FIRST).


func _init() -> void:
	once_flag = "met_mara"
	repeat = StoryText.MARA_REPEAT


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.MARA_FIRST)
