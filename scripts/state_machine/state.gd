class_name State
extends Node
## One mode a character can be in (Move, Attack, Hurt, Dead...).
## Only the current state's physics_update() runs each frame.
## Override the functions you need; leave the rest.

## The character this state controls (the scene's root node, e.g. the Player).
var actor: Node
var machine: StateMachine


## Called when we switch INTO this state. `msg` can carry extra info, e.g. {"heavy": true}.
func enter(_msg := {}) -> void:
	pass


## Called when we switch OUT of this state. Clean up here (e.g. switch hitboxes off).
func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass
