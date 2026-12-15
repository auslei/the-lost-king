extends Cutscene
## First talk with the Old Wanderer: the End World, the lost King.


func _init() -> void:
	once_flag = "met_wanderer"
	repeat = StoryText.WANDERER_REPEAT


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.WANDERER_FIRST)
