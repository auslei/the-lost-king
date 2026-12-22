extends State
## Overhead slam: lifts the bell high (red, a long wind-up) → smashes it down just
## in front of him → the bell is stuck in the ground for a while (he is wide open).
## Heavy, but short: step back or roll behind him, then punish.

var _time := 0.0
var _slammed := false


func enter(_msg := {}) -> void:
	var e: BellWarden = actor
	_time = 0.0
	_slammed = false
	e.face_player()
	e.velocity.x = 0.0
	e.pose(&"slam", 0)  # bell overhead
	e.set_color(BellWarden.WARN)


func exit() -> void:
	var e: BellWarden = actor
	e.slam_hitbox.deactivate()
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: BellWarden = actor
	_time += delta
	var windup := e.slam_windup / e.tempo()
	if not _slammed and _time >= windup:
		_slammed = true
		e.set_color(e.normal_color())
		e.pose(&"slam", 1)  # bell on the ground
		e.slam_hitbox.activate(e.slam_damage)
		e.ring(0.6)
		Spark.spawn(e, Vector2(e.facing() * 30.0, -4.0), Color(1.0, 0.8, 0.5), 18.0)
	elif _slammed and _time >= windup + e.slam_hit_time:
		e.slam_hitbox.deactivate()
		if _time >= windup + e.slam_hit_time + e.slam_recover / e.tempo():
			machine.change_to(&"Stalk")
			return
	e.brake(delta)
	e.apply_gravity(delta)
	e.move_and_slide()
