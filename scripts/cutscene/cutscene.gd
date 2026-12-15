class_name Cutscene
extends RefCounted
## One scripted scene. Make a new script that extends Cutscene, set `once_flag`
## in _init, and write play() as a list of director steps, each with `await`:
##
##   await d.say("Knight", "Where am I?")
##   await d.walk(d.player, 120.0)
##   await d.wait(0.5)
##
## Run it with CutsceneDirector.run(level, MyCutscene.new()).

## When set, the scene plays only once: this flag is saved when it ends.
var once_flag := ""
## Optional [speaker, text] an NPC says on later talks, once this scene has played.
var repeat := []
## Who the knight is talking to (set by Npc). The knight steps beside them and faces them first.
var partner: Node2D


## Override this. `d` is the CutsceneDirector running the scene.
func play(_d: CutsceneDirector) -> void:
	pass


## A one-line scene, e.g. an NPC repeating itself.
class OneLine extends Cutscene:
	var speaker: String
	var text: String

	func _init(who: String, what: String) -> void:
		speaker = who
		text = what

	func play(d: CutsceneDirector) -> void:
		await d.say(speaker, text)
