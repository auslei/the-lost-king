extends Npc
## Corin gives the quest "The Stolen Wife". Unlike the others he has a second scene:
## once the giant is beaten, you tell him, and he pays you (once).

const CorinThanks := preload("res://scenes/cutscenes/corin_thanks.gd")


func pick_scene() -> Cutscene:
	if "horned_giant" in GameState.defeated_bosses and not GameState.has_flag("told_corin"):
		return CorinThanks.new()
	return super()
