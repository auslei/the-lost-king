extends State
## Phase change: he stops, roars, flashes and can't be hurt for a moment.
## Then phase 2 begins: faster, and with rockfalls.

var _time := 0.0


func enter(_msg := {}) -> void:
	var e: HornedGiant = actor
	_time = 0.0
	e.velocity.x = 0.0
	e.hurtbox.invincible = true
	e.sprite.play(&"roar")
	e.rockfall_wait = 0.0  # the first rockfall may come at once
	Sfx.play(e, Sfx.ROAR, 0.8)
	PopupText.spawn(e, "ENRAGED", Color(1.0, 0.3, 0.2), Vector2(-24, -120))


func exit() -> void:
	var e: HornedGiant = actor
	e.hurtbox.invincible = false
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: HornedGiant = actor
	_time += delta
	var pulse := absf(sin(_time * 14.0))  # pulse red
	e.set_color(Color(1.0 + pulse, 0.6, 0.6))
	e.apply_gravity(delta)
	e.move_and_slide()
	if _time >= e.roar_time:
		machine.change_to(&"Stalk")
