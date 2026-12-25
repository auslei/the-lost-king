extends State
## Horns first, in three phases:
##   WIND-UP (crouches on the spot, red) — your cue. He keeps facing you until he goes.
##   → RUN (straight ahead; he can't turn). Can't be blocked: roll through him.
##   → RECOVER (skids to a stop and catches his breath).
## Running into a wall → "Stagger": stunned, and your next hit is a critical.

enum Phase { WINDUP, RUN, RECOVER }

var _phase := Phase.WINDUP
var _time := 0.0
var _start_x := 0.0


func enter(_msg := {}) -> void:
	var e: HornedGiant = actor
	_phase = Phase.WINDUP
	_time = 0.0
	e.velocity.x = 0.0
	e.sprite.play(&"windup")
	e.set_color(HornedGiant.WARN)
	Sfx.play(e, Sfx.SNORT, 0.7)


func exit() -> void:
	var e: HornedGiant = actor
	e.hitbox.deactivate()
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: HornedGiant = actor
	_time += delta
	e.apply_gravity(delta)
	match _phase:
		Phase.WINDUP:
			e.face_player()
			e.move_and_slide()
			if _time >= e.telegraph_time / e.tempo():
				_phase = Phase.RUN
				_start_x = e.global_position.x
				e.set_color(e.normal_color())
				e.sprite.play(&"run")
				e.hitbox.activate(e.attack_damage)
				Sfx.play(e, Sfx.GROWL, 0.7)
		Phase.RUN:
			_run(e, delta)
		Phase.RECOVER:
			e.brake(delta)
			e.keep_off_ledges()  # the skid mustn't carry him over an edge
			e.move_and_slide()
			if _time >= e.recover_time / e.tempo():
				machine.change_to(&"Stalk")


func _run(e: HornedGiant, delta: float) -> void:
	var direction := e.facing()
	e.velocity.x = move_toward(e.velocity.x, direction * e.charge_speed, e.charge_acceleration * delta)
	var at_ledge := e.keep_off_ledges()
	e.move_and_slide()
	if e.is_on_wall() and e.get_wall_normal().x * direction < 0.0:
		Sfx.play(e, Sfx.IMPACT, 0.8)
		Spark.spawn(e, Vector2(direction * 30.0, -60.0), Color(0.8, 0.75, 0.68), 24.0)
		machine.change_to(&"Stagger")
	elif at_ledge or absf(e.global_position.x - _start_x) >= e.charge_distance:
		_phase = Phase.RECOVER
		_time = 0.0
		e.hitbox.deactivate()
		e.sprite.play(&"windup")  # the crouch again, but not red: out of breath
