extends State
## Dodge roll. Moves fast in one direction; invincible for the middle part
## (the "i-frames"). The knight turns see-through while invincible.

var _time := 0.0
var _direction := 1.0


func enter(_msg := {}) -> void:
	var p: Player = actor
	_time = 0.0
	var input := p.input_direction()
	_direction = signf(input) if input != 0.0 else p.facing()  # roll where you point, else forward
	p.update_facing(_direction)
	p.play_anim(&"roll")


func exit() -> void:
	var p: Player = actor
	p.hurtbox.invincible = false
	p.sprite.modulate = Color.WHITE


func physics_update(delta: float) -> void:
	var p: Player = actor
	_time += delta
	var invincible := _time >= p.roll_iframes_start and _time < p.roll_iframes_end
	p.hurtbox.invincible = invincible
	p.sprite.modulate = Color(1, 1, 1, 0.5) if invincible else Color.WHITE

	p.velocity.x = _direction * p.roll_speed
	p.apply_gravity(delta)
	p.move_and_slide()
	if _time >= p.roll_time:
		machine.change_to(&"Move")
