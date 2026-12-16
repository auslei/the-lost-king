extends Cutscene
## The loose shutter on the Weaver house roof: the knight finds the King's trace.
## The HiddenDoor shows the "To be continued" screen when this ends.


func _init() -> void:
	once_flag = "found_hidden_door"


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.HIDDEN_DOOR)
