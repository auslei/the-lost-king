class_name Npc
extends Area2D
## Someone to talk to. Walk up and press E.
##   First time: plays `conversation` (a Cutscene script with a once_flag).
##   After that: says the conversation's `repeat` line (text lives in StoryText).
##   With a `quest`: gives it at the end of the first talk (or in the next one, if you met before).

## How far away the knight stands when talking to it.
@export var talk_distance := 28.0
## The first conversation: a script that extends Cutscene.
@export var conversation: Script
## The id of the quest this person gives (see Quests). Empty = none.
@export var quest := ""

@onready var sprite: Node2D = $Sprite
@onready var prompt: Label = $Prompt

var _player: Player


func _ready() -> void:
	prompt.text = TouchControls.prompt(prompt.text)  # "Stick up" on phones
	prompt.visible = false
	if quest != "":
		var mark := QuestMark.new()
		mark.name = "QuestMark"
		mark.quest = quest
		mark.position.y = prompt.position.y - 3  # just above the "Talk" prompt
		add_child(mark)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	# Look at the player while they're near.
	sprite.scale.x = -1.0 if _player.global_position.x < global_position.x else 1.0
	prompt.visible = _player.machine.is_in(&"Move") and can_talk()
	if prompt.visible and Input.is_action_just_pressed("interact"):
		talk()


func talk() -> void:
	var level := _find_level()
	if level == null or not can_talk():
		return
	var scene := pick_scene()
	if scene:
		scene.partner = self
		CutsceneDirector.run(level, scene)


## Some people can't be talked to all the time: their script overrides this.
func can_talk() -> bool:
	return true


## What this person says now (null = nothing). Override it for someone with more to say.
func pick_scene() -> Cutscene:
	var first: Cutscene = conversation.new() if conversation else null
	var is_new := first != null and not GameState.has_flag(first.once_flag)
	if Quests.is_waiting(quest) or Quests.is_owed_thanks(quest):
		return QuestTalk.new(quest, first if is_new else null)
	if is_new:
		return first
	if first and not first.repeat.is_empty():
		return Cutscene.OneLine.new(first.repeat[0], first.repeat[1])
	return null


func _find_level() -> Level:
	var n: Node = get_parent()
	while n and not n is Level:
		n = n.get_parent()
	return n


func _on_body_entered(body: Node) -> void:
	if body is Player:
		_player = body


func _on_body_exited(body: Node) -> void:
	if body == _player:
		_player = null
		prompt.visible = false
