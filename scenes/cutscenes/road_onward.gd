extends Cutscene
## End of the Cemetery, once Ashmaw is beaten: a stand-in until the next area exists.


func _init() -> void:
	once_flag = "road_onward"


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.ROAD_ONWARD)
