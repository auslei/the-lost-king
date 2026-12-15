extends State
## One swing in three phases — the rhythm the player learns to read:
##   WIND-UP (red, `telegraph_time`)  →  STRIKE (hitbox on, lunge)  →  RECOVER (open to punishment)
## The pack has no skeleton attack frames yet, so the wind-up holds a pose and
## glows red; the strike is a lunge.

const WARN := Color(1.0, 0.35, 0.35)

enum Phase { WINDUP, STRIKE, RECOVER }
var _phase := Phase.WINDUP
var _time := 0.0


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_phase = Phase.WINDUP
	_time = 0.0
	e.face_player()
	e.velocity.x = 0.0
	e.sprite.pause()
	e.set_color(WARN)


func exit() -> void:
	var e: Enemy = actor
	e.hitbox.deactivate()
	e.set_color(e.normal_color())
	e.sprite.play()


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	match _phase:
		Phase.WINDUP:
			if _time >= e.telegraph_time:
				_phase = Phase.STRIKE
				_time = 0.0
				e.set_color(e.normal_color())
				e.hitbox.activate(e.attack_damage)
				e.velocity.x = e.facing() * e.lunge_speed
		Phase.STRIKE:
			if _time >= e.strike_time:
				_phase = Phase.RECOVER
				_time = 0.0
				e.hitbox.deactivate()
		Phase.RECOVER:
			if _time >= e.recover_time:
				machine.change_to(&"Chase")
				return
	if _phase != Phase.STRIKE:
		e.velocity.x = move_toward(e.velocity.x, 0.0, 800.0 * delta)
	e.keep_off_ledges()  # the lunge mustn't carry it off a ledge
	e.apply_gravity(delta)
	e.move_and_slide()
