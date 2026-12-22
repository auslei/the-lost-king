extends "res://scenes/enemies/states/stagger.gd"
## The normal stun (see stagger.gd), for mobs that have a picture for it:
## shows their "stunned" animation instead of freezing on whatever frame was playing.


func enter(msg := {}) -> void:
	var e: Enemy = actor
	e.sprite.play(&"stunned")
	super.enter(msg)
