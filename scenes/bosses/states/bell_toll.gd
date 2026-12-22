extends State
## Phase 2 only. Holds the bell up (red) → strikes it → a shock wave runs along the
## ground to the left and to the right → recover.
## The wave can't be blocked: jump over it or roll through it.

var _time := 0.0
var _rung := false


func enter(_msg := {}) -> void:
	var e: BellWarden = actor
	_time = 0.0
	_rung = false
	e.face_player()
	e.velocity.x = 0.0
	e.pose(&"slam", 2)  # bell held up
	e.set_color(BellWarden.WARN)
	e.toll_wait = e.toll_cooldown / e.tempo()


func exit() -> void:
	var e: BellWarden = actor
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: BellWarden = actor
	_time += delta
	var windup := e.toll_windup / e.tempo()
	if not _rung and _time >= windup:
		_rung = true
		e.set_color(e.normal_color())
		e.ring()
		for direction in [-1.0, 1.0]:
			var wave := ShockWave.spawn(e.get_parent(), e.global_position, direction, e.wave_damage, e.wave_speed, e.wave_distance)
			e.died.connect(wave.queue_free)  # a wave must not hurt the knight after the boss is beaten
	elif _rung and _time >= windup + e.toll_recover / e.tempo():
		machine.change_to(&"Stalk")
		return
	e.brake(delta)
	e.apply_gravity(delta)
	e.move_and_slide()
