extends State
## Phase change: it stops, flashes and can't be hurt for a moment ("ENRAGED").
## Then phase 2 begins: faster, and it can Charge.

var _time := 0.0


func enter(_msg := {}) -> void:
	var e: Hellcat = actor
	_time = 0.0
	e.velocity.x = 0.0
	e.hitbox.deactivate()
	e.hurtbox.invincible = true
	e.crouch(0.0)
	e.pose(3)
	Sfx.play(e, Sfx.ROAR)
	PopupText.spawn(e, "ENRAGED", Color(1.0, 0.3, 0.2), Vector2(-24, -80))


func exit() -> void:
	var e: Hellcat = actor
	e.hurtbox.invincible = false
	e.body.scale.y = 1.0
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: Hellcat = actor
	_time += delta
	# Pulse red and swell a little.
	var pulse := absf(sin(_time * 14.0))
	e.set_color(Color(1.0 + pulse, 0.6, 0.6))
	e.body.scale.y = 1.0 + 0.1 * pulse
	e.brake(delta)
	e.apply_gravity(delta)
	e.move_and_slide()
	if _time >= e.roar_time:
		machine.change_to(&"Stalk")
