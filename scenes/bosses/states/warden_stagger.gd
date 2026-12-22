extends "res://scenes/enemies/states/stagger.gd"
## Stunned by a parry: the normal Stagger, but down on one knee.


func enter(msg := {}) -> void:
	var e: BellWarden = actor
	e.slam_hitbox.deactivate()
	e.pose(&"slam", 3)  # the kneeling picture
	super(msg)
