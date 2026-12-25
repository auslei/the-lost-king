extends Cutscene
## At the rockfall under the summit: the knight thinks of asking in town.


func _init() -> void:
	once_flag = "rockfall_hint"


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.ROCKFALL_HINT)
