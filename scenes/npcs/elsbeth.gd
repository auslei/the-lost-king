extends Npc
## Corin's wife. She is in the level twice, and only one of them is there at a time:
##   on the summit: sits and waits until the giant is beaten, then stands and can be
##     talked to. Gone once Corin has been told.
##   `at_home`, beside Corin: only there once he has been told.

@export var at_home := false


func _ready() -> void:
	super()
	GameState.changed.connect(_refresh)
	_refresh()


func can_talk() -> bool:
	return GameState.has_flag("told_corin") if at_home else "horned_giant" in GameState.defeated_bosses


func pick_scene() -> Cutscene:
	return Cutscene.OneLine.new(StoryText.ELSBETH_HOME[0], StoryText.ELSBETH_HOME[1]) if at_home else super()


func _refresh() -> void:
	if at_home:
		visible = can_talk()
	elif GameState.has_flag("told_corin"):
		queue_free()
	(sprite as AnimatedSprite2D).play(&"idle" if can_talk() else &"sit")
