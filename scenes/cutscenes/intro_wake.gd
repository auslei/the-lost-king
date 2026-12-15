extends Cutscene
## New game: the knight wakes at the shrine with no memory.
## The shrine becomes the respawn point straight away.


func _init() -> void:
	once_flag = "intro_seen"


func play(d: CutsceneDirector) -> void:
	var shrine: Shrine = d.level.get_node_or_null("Shrine")
	if shrine:
		d.player.global_position.x = shrine.global_position.x
		GameState.shrine_id = shrine.shrine_id
	d.pose(d.player, &"crouch")  # kneeling, just come to
	await d.fade_in(1.5)
	await d.wait(0.5)
	await d.say(StoryText.INTRO[0][0], StoryText.INTRO[0][1])
	d.pose(d.player, &"")  # stands up
	await d.wait(0.4)
	await StoryText.say_all(d, StoryText.INTRO.slice(1))
