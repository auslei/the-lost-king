class_name FogGate
extends Node2D
## A wall of fog in front of a boss. Stand at it and press E to walk through
## (one way: from its left side). That wakes the boss. You can't go back until
## the boss is dead; once it's beaten the gate is gone for good.

## The boss behind this gate.
@export var boss: Boss
## How far past the gate you appear when walking through.
@export var step_through := 32.0

@onready var zone: Area2D = $Zone
@onready var prompt: Label = $Prompt

var _player: Player
var _time := 0.0


func _ready() -> void:
	prompt.text = TouchControls.prompt(prompt.text)  # "Stick up" on phones
	if boss == null or not is_instance_valid(boss) or boss.boss_id in GameState.defeated_bosses:
		queue_free()  # boss already beaten: no fog
		return
	prompt.visible = false
	zone.body_entered.connect(_on_body_entered)
	zone.body_exited.connect(_on_body_exited)
	boss.died.connect(queue_free)


func _physics_process(_delta: float) -> void:
	prompt.visible = _player != null and _player.machine.is_in(&"Move")
	if _player and _player.machine.is_in(&"Move") and Input.is_action_just_pressed("interact"):
		enter()


## Move the player through and start the fight.
func enter() -> void:
	var p := _player if _player else get_tree().get_first_node_in_group("player")
	p.global_position.x = global_position.x + step_through
	prompt.visible = false
	_player = null
	boss.wake()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Drifting see-through fog bands.
func _draw() -> void:
	for i in 6:
		var y := -i * 32.0 - 32.0
		var drift := sin(_time * 1.5 + i) * 3.0
		draw_rect(Rect2(-8 + drift, y, 16, 32), Color(0.85, 0.85, 0.95, 0.35))
		draw_rect(Rect2(-4 - drift, y + 6, 8, 20), Color(1, 1, 1, 0.25))


func _on_body_entered(body: Node) -> void:
	if body is Player:
		_player = body
		prompt.visible = true


func _on_body_exited(body: Node) -> void:
	if body == _player:
		_player = null
		prompt.visible = false
