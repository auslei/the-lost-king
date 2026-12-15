class_name TriggerZone
extends Area2D
## An invisible zone: when the player walks in, a cutscene plays (once, if the
## cutscene has a once_flag). Size it with its CollisionShape2D child.
## It waits until the player is free (not rolling, attacking, hurt or dead) and
## no other scene is playing, as long as they're still inside.

## A script that extends Cutscene.
@export var cutscene: Script
## Optional: a boss id (e.g. "hellcat"). The zone stays quiet until that boss is beaten.
@export var after_boss := ""

var _player: Player


func _ready() -> void:
	body_entered.connect(func(b): if b is Player: _player = b)
	body_exited.connect(func(b): if b == _player: _player = null)


func _physics_process(_delta: float) -> void:
	if _player == null or cutscene == null or not _player.machine.is_in(&"Move"):
		return
	if CutsceneDirector.is_playing(get_tree()):
		return
	if after_boss != "" and not after_boss in GameState.defeated_bosses:
		return
	var scene: Cutscene = cutscene.new()
	if scene.once_flag != "" and GameState.has_flag(scene.once_flag):
		return
	var level := get_parent()
	while level and not level is Level:
		level = level.get_parent()
	if level:
		CutsceneDirector.run(level, scene)
