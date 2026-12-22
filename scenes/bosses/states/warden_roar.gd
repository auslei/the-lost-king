extends State
## Phase change: he stops, holds the bell high, flashes and can't be hurt for a moment.
## Then phase 2 begins: faster, and he can Toll.

var _time := 0.0


func enter(_msg := {}) -> void:
	var e: BellWarden = actor
	_time = 0.0
	e.velocity.x = 0.0
	e.hurtbox.invincible = true
	e.pose(&"slam", 2)  # bell held up
	e.ring(0.35)
	e.toll_wait = 0.0  # the first toll may come at once
	PopupText.spawn(e, "ENRAGED", Color(1.0, 0.3, 0.2), Vector2(-24, -110))


func exit() -> void:
	var e: BellWarden = actor
	e.hurtbox.invincible = false
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: BellWarden = actor
	_time += delta
	var pulse := absf(sin(_time * 14.0))  # pulse red
	e.set_color(Color(1.0 + pulse, 0.6, 0.6))
	e.brake(delta)
	e.apply_gravity(delta)
	e.move_and_slide()
	if _time >= e.roar_time:
		machine.change_to(&"Stalk")
