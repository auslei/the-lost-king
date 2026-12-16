extends Cutscene
## First talk with a Hollowmere villager (text: StoryText.BRAM_FIRST).


func _init() -> void:
	once_flag = "met_bram"
	repeat = StoryText.BRAM_REPEAT


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.BRAM_FIRST)
