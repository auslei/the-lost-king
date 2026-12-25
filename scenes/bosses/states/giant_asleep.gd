extends State
## Before the fight: stands still and dark until Boss.wake() (the fog gate calls it).
## He can't be hurt while asleep: no chipping him down from outside the fog gate.


func enter(_msg := {}) -> void:
	var e: HornedGiant = actor
	e.sprite.play(&"stand")
	e.set_color(Color(0.5, 0.5, 0.6))
	e.hurtbox.invincible = true


func exit() -> void:
	var e: HornedGiant = actor
	e.set_color(e.normal_color())
	e.hurtbox.invincible = false


func physics_update(delta: float) -> void:
	var e: HornedGiant = actor
	e.apply_gravity(delta)
	e.move_and_slide()
