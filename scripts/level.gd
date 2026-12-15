class_name Level
extends Node2D
## Shared by every level (the Arena now, real levels in M9).
## On load it: connects the HUD, puts you at your last shrine, lays out your lost
## Ashes if you died here, and opens the shrine menu if you just rested.
## When you die it drops your Ashes, saves, and reloads the level.
##
## Needs two children named Player and Hud.

## Plays when the level loads, unless its once_flag is already set (a Cutscene script).
@export var intro_cutscene: Script
## Seconds to wait after dying before the level reloads.
@export var restart_delay := 2.0

@onready var player: Player = $Player
@onready var hud: Hud = $Hud


func _ready() -> void:
	hud.bind(player)
	for boss in get_tree().get_nodes_in_group("boss"):
		if is_ancestor_of(boss):
			boss.woke.connect(hud.show_boss.bind(boss))
	player.died.connect(_on_player_died)
	var shrine := _find_shrine(GameState.shrine_id)
	if shrine:
		player.global_position = shrine.global_position
	var pile := GameState.dropped
	if not pile.is_empty() and pile.scene == scene_file_path:
		AshPile.spawn(self, Vector2(pile.x, pile.y))
	if intro_cutscene:
		var intro: Cutscene = intro_cutscene.new()
		if GameState.has_flag(intro.once_flag):
			pass
		elif GameState.resting or GameState.shrine_id != "":
			GameState.set_flag(intro.once_flag)  # a save from before the intro existed: already past the start
		else:
			CutsceneDirector.run(self, intro)
	if GameState.resting:
		GameState.resting = false
		player.focus.gain(player.focus.max_focus)  # resting refills Focus
		ShrineMenu.open(self, player)


func _find_shrine(id: String) -> Shrine:
	for s in get_tree().get_nodes_in_group("shrine"):
		if s.shrine_id == id and is_ancestor_of(s):
			return s
	return null


## Reload the level: every enemy comes back. Only when this level is the running
## scene (tests build levels by hand and check the result themselves).
func restart() -> void:
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()


func _on_player_died() -> void:
	GameState.drop_ashes(scene_file_path, player.global_position)
	GameState.save()
	await get_tree().create_timer(restart_delay).timeout
	restart()
