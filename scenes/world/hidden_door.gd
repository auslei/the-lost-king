class_name HiddenDoor
extends Area2D
## A secret way in (the loose shutter on the Weaver house roof). It has no picture
## of its own: place it over a window or door drawn in the background.
## Stand at it and press interact (Up / E, pad Y, stick up): the knight says a few
## lines, then the "To be continued" screen shows. That's the end of the game for now.

@onready var prompt: Label = $Prompt

var _player: Player


func _ready() -> void:
	prompt.text = TouchControls.prompt(prompt.text)  # "Stick up" on phones
	prompt.visible = false
	body_entered.connect(func(b): if b is Player: _player = b)
	body_exited.connect(func(b): if b == _player: _player = null)


func _physics_process(_delta: float) -> void:
	var free := _player != null and _player.machine.is_in(&"Move") and _player.is_on_floor()
	prompt.visible = free
	if free and Input.is_action_just_pressed("interact"):
		enter()


func enter() -> void:
	var level := get_tree().current_scene if get_tree().current_scene is Level else _find_level()
	if level == null:
		return
	var d := CutsceneDirector.run(level, load("res://scenes/cutscenes/hidden_door.gd").new())
	if d:
		d.finished.connect(func(): EndScreen.open(level))


func _find_level() -> Level:
	var n: Node = get_parent()
	while n and not n is Level:
		n = n.get_parent()
	return n
