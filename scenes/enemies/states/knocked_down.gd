extends "res://scenes/enemies/states/stagger.gd"
## A flyer's stun ("Stagger"): a parry puts out the Fire Skull's flames and it
## drops to the ground, where you can hit it for a critical. Then it flies back up.
## Same as the normal stun, but it falls even though it's a flyer.


func enter(msg := {}) -> void:
	super(msg)
	var e: Enemy = actor
	e.velocity.y = 0.0
	e.sprite.play(&"stunned")


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time_left -= delta
	e.velocity.x = move_toward(e.velocity.x, 0.0, 300.0 * delta)
	e.velocity.y = minf(e.velocity.y + Enemy.GRAVITY * delta, 400.0)
	e.move_and_slide()
	if _time_left <= 0.0:
		machine.change_to(e.engage_state)
