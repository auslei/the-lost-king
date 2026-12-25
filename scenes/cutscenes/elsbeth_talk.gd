extends Cutscene
## Elsbeth, freed on the summit (text: StoryText.ELSBETH_FREED).


func _init() -> void:
	once_flag = "met_elsbeth"
	repeat = StoryText.ELSBETH_REPEAT


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.ELSBETH_FREED)
