extends State
## The Hell Hound's attack: a leap at the player, in three phases:
##   WIND-UP (crouch + red glow, the enemy's `telegraph_time`) → LEAP (a jump arc
##   toward where the player was, bite hitbox on) → RECOVER (lands and pants for
##   `recover_time`: your window to punish it).
## Damage is the enemy's `attack_damage`. The leap aims at where the player stood
## when the wind-up ended, so moving away during the wind-up makes it miss.

## How hard it jumps up (px/s). Higher = a taller, longer arc.
@export var jump_speed := 220.0
## Its fastest sideways speed in the air (px/s). Caps how far one leap can go.
@export var max_leap_speed := 260.0
## Aims this many px short of the player, so it lands snapping at them, not on top of them.
@export var land_short := 16.0

const WARN := Color(1.0, 0.35, 0.35)

enum Phase { WINDUP, LEAP, RECOVER }
var _phase := Phase.WINDUP
var _time := 0.0


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_phase = Phase.WINDUP
	_time = 0.0
	e.face_player()
	e.velocity.x = 0.0
	e.sprite.play(&"jump")
	e.sprite.pause()
	e.sprite.frame = 0  # crouched, ready to spring
	e.set_color(WARN)


func exit() -> void:
	var e: Enemy = actor
	e.hitbox.deactivate()
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	match _phase:
		Phase.WINDUP:
			if _time >= e.telegraph_time:
				_leap(e)
		Phase.LEAP:
			# A frame or two after take-off we are in the air; touching the floor
			# again after that means we've landed.
			if _time > 0.1 and e.is_on_floor():
				_phase = Phase.RECOVER
				_time = 0.0
				e.hitbox.deactivate()
				e.sprite.play(&"idle")
		Phase.RECOVER:
			e.velocity.x = move_toward(e.velocity.x, 0.0, 1200.0 * delta)
			if _time >= e.recover_time:
				machine.change_to(&"Chase")
				return
	e.apply_gravity(delta)
	e.move_and_slide()


func _leap(e: Enemy) -> void:
	_phase = Phase.LEAP
	_time = 0.0
	e.set_color(e.normal_color())
	e.face_player()
	var air_time := 2.0 * jump_speed / Enemy.GRAVITY  # up and back down to the same height
	var distance := 0.0
	if e.player():
		# Land just short of the player (we're solid, we can't land inside them).
		distance = e.player().global_position.x - e.global_position.x - e.facing() * land_short
	var speed_x := clampf(distance / air_time, -max_leap_speed, max_leap_speed)
	if not _floor_below(e, e.global_position.x + speed_x * air_time):
		speed_x = 0.0  # it would land in a pit: hop on the spot instead
	e.velocity = Vector2(speed_x, -jump_speed)
	e.hitbox.activate(e.attack_damage)
	e.sprite.play(&"jump")
	Sfx.play(e, Sfx.JUMP, 1.3)


## Is there ground (or a one-way platform) at `x`, no deeper than the enemy's
## `max_step_down` below its feet?
func _floor_below(e: Enemy, x: float) -> bool:
	var from := Vector2(x, e.global_position.y - 4.0)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 4.0 + e.max_step_down), 1 | 32)  # world + platforms
	return not e.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
