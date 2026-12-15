extends State
## Stunned by a parry: frozen and purple. The next hit is a critical (see Enemy._on_hurt).

const STUN := Color(0.7, 0.4, 1.0)

var _time_left := 0.0


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_time_left = e.stagger_time
	if e.hitbox:
		e.hitbox.deactivate()
	e.velocity.x = -e.facing() * 50.0  # knocked back a little
	e.sprite.pause()
	e.set_color(STUN)


func exit() -> void:
	var e: Enemy = actor
	e.set_color(e.normal_color())
	e.sprite.play()


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time_left -= delta
	e.velocity.x = move_toward(e.velocity.x, 0.0, 300.0 * delta)
	e.apply_gravity(delta)
	e.move_and_slide()
	if _time_left <= 0.0:
		machine.change_to(e.engage_state)
