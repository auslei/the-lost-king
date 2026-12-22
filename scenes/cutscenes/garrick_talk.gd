extends Cutscene
## First talk with Old Garrick, who keeps the gate at the end of Hollowmere (text: StoryText.GARRICK_FIRST).


func _init() -> void:
	once_flag = "met_garrick"
	repeat = StoryText.GARRICK_REPEAT


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.GARRICK_FIRST)
