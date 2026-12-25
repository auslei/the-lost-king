extends "res://scenes/enemies/states/dead.gd"
## The normal death puff, blown up to the size of a giant.

@export var puff_scale := 1.8


func enter(msg := {}) -> void:
	super(msg)
	var e: HornedGiant = actor
	e.sprite.scale = Vector2.ONE * puff_scale
