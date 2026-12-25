extends Cutscene
## First talk with Corin (text: StoryText.CORIN_FIRST), and what he repeats after it.


func _init() -> void:
	once_flag = "met_corin"
	repeat = StoryText.CORIN_DONE if GameState.has_flag("told_corin") else StoryText.CORIN_REPEAT


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.CORIN_FIRST)
