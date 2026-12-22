extends State
## Dodge roll. Moves fast in one direction; invincible for the middle part
## (the "i-frames"). The knight spins, leaves ghost images behind, and turns
## see-through while invincible.

## Where the crouched knight's middle is, relative to its feet (for spinning).
const SPIN_CENTER := Vector2(0, -16)
const GHOST_EVERY := 0.05  # seconds between ghost images

var _time := 0.0
var _direction := 1.0
var _ghost_timer := 0.0
var _normal_offset: Vector2
var _normal_position: Vector2


func enter(_msg := {}) -> void:
	var p: Player = actor
	_time = 0.0
	_ghost_timer = 0.0
	var input := p.input_direction()
	_direction = signf(input) if input != 0.0 else p.facing()  # roll where you point, else forward
	p.update_facing(_direction)
	p.play_anim(&"roll")
	Sfx.play(p, Sfx.ROLL)
	# Move the sprite's pivot to the knight's middle so it spins in place, not around its feet.
	_normal_offset = p.sprite.offset
	_normal_position = p.sprite.position
	p.sprite.position = _normal_position + SPIN_CENTER
	p.sprite.offset = _normal_offset - SPIN_CENTER


func exit() -> void:
	var p: Player = actor
	p.hurtbox.invincible = false
	p.sprite.modulate = Color.WHITE
	p.sprite.rotation = 0.0
	p.sprite.position = _normal_position
	p.sprite.offset = _normal_offset


func physics_update(delta: float) -> void:
	var p: Player = actor
	_time += delta
	var invincible := _time >= p.roll_iframes_start and _time < p.roll_iframes_end
	p.hurtbox.invincible = invincible
	p.sprite.modulate = Color(1, 1, 1, 0.5) if invincible else Color.WHITE
	# One full forward spin over the roll. (Body is mirrored when facing left, so this spins the right way.)
	p.sprite.rotation = TAU * clampf(_time / p.roll_time, 0.0, 1.0)

	_ghost_timer -= delta
	if _ghost_timer <= 0.0:
		_ghost_timer = GHOST_EVERY
		Afterimage.spawn_from(p.sprite)

	p.velocity.x = _direction * p.roll_speed
	p.apply_gravity(delta)
	p.move_and_slide()
	if _time >= p.roll_time:
		machine.change_to(&"Move")
