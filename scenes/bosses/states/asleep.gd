extends State
## Before the fight: lies still and dark until Boss.wake() (fog gate).
## It can't be hurt while asleep: no chipping it down from outside the fog gate.


func enter(_msg := {}) -> void:
	var e: Hellcat = actor
	e.pose(0)
	e.set_color(Color(0.5, 0.5, 0.6))
	e.hurtbox.invincible = true


func exit() -> void:
	var e: Hellcat = actor
	e.set_color(e.normal_color())
	e.hurtbox.invincible = false


func physics_update(delta: float) -> void:
	var e: Hellcat = actor
	e.apply_gravity(delta)
	e.move_and_slide()
