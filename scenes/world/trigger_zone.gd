class_name TriggerZone
extends Area2D
## An invisible zone: when the player walks in, a cutscene plays (once, if the
## cutscene has a once_flag). Size it with its CollisionShape2D child.
## With a `speaker` instead of a cutscene, that person stops the knight to give his quest.
## It waits until the player is free (not rolling, attacking, hurt or dead) and
## no other scene is playing, as long as they're still inside.

## A script that extends Cutscene.
@export var cutscene: Script
## Or: somebody who speaks up by himself, for as long as his quest is waiting to be given.
@export var speaker: Npc
## Optional: a boss id (e.g. "hellcat"). The zone stays quiet until that boss is beaten.
@export var after_boss := ""
## Seconds the knight must stay on the ground inside the zone first (0 = plays at once).
## A jump starts the wait again: he isn't interrupted while he tries to get past something.
@export var settle_time := 0.0

var _player: Player
var _settled := 0.0


func _ready() -> void:
	body_entered.connect(func(b): if b is Player: _player = b)
	body_exited.connect(func(b): if b == _player: _player = null)


func _physics_process(delta: float) -> void:
	_settled = _settled + delta if _player and _player.is_on_floor() else 0.0
	if _player == null or not _player.machine.is_in(&"Move"):
		return
	if _settled < settle_time or CutsceneDirector.is_playing(get_tree()):
		return
	if after_boss != "" and not after_boss in GameState.defeated_bosses:
		return
	if speaker and Quests.is_waiting(speaker.quest):
		speaker.talk()
		return
	if cutscene == null:
		return
	var scene: Cutscene = cutscene.new()
	if scene.once_flag != "" and GameState.has_flag(scene.once_flag):
		return
	var level := get_parent()
	while level and not level is Level:
		level = level.get_parent()
	if level:
		CutsceneDirector.run(level, scene)
