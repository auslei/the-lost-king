extends Cutscene
## You tell Corin that his wife is free. He pays you, and then she comes home.

const QUEST := "stolen_wife"
const ASHES := 500
const RARE_SHARDS := 2


func play(d: CutsceneDirector) -> void:
	await StoryText.say_all(d, StoryText.QUEST_THANKS[QUEST])
	# Told and paid in one save: quitting can neither lose the reward nor give it twice.
	Pickup.give(Pickup.Kind.ASHES, ASHES)
	Pickup.give(Pickup.Kind.RARE_SHARD, RARE_SHARDS)
	GameState.set_flag("met_corin")
	GameState.set_flag("told_corin")
	Quests.give(QUEST)  # only does something if he had never asked: then it is recorded as done
	GameState.save()
	# Some time goes by in the dark; then Elsbeth stands beside him (see elsbeth.gd).
	d.box().visible = false
	await d.fade_in(1.2)
	for reward in [[Pickup.Kind.ASHES, ASHES], [Pickup.Kind.RARE_SHARD, RARE_SHARDS]]:
		PopupText.spawn(d.player, Pickup.text(reward[0], reward[1]), Pickup.COLORS[reward[0]], Vector2(-20, -50 - 6 * reward[0]))
