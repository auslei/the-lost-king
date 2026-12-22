extends State
## The Carrion Crow before it has seen you: it sits on its perch and does not move.
## When you come near (the Enemy's `detect_range` / `detect_height`) it attacks
## (state "Swoop": a caw, then a dive).
##
## The node is called "Patrol" in the crow's scene, like every mob's "not angry
## yet" state: Enemy._on_hurt wakes a mob that is hit while in "Patrol", so a
## crow you hit from far away takes off too.


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	e.velocity = Vector2.ZERO
	e.set_color(e.normal_color())
	e.sprite.play(&"perch")
	# "Hover" (drift.gd) flies home when it loses you, and takes the height it
	# first hovers at as home. For the crow that would be the bottom of its first
	# dive, so tell it now: home is the perch.
	machine.get_node("Hover")._home_y = e.global_position.y


func physics_update(_delta: float) -> void:
	var e: Enemy = actor
	if e.can_see_player():
		machine.change_to(&"Swoop")
