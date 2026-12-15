extends Cutscene
## First time near the fog gate: a hint that the boss waits behind it.


func _init() -> void:
	once_flag = "fog_warning"


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.FOG_WARNING)
