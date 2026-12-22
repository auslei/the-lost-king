extends State
## Bell swing: wind-up with the bell behind him (red) → a wide arc in front, with a
## step forward → the bell drops low → recover (he is open).
## Block it, parry it, or step back out of reach.

var _time := 0.0
var _swung := false


func enter(_msg := {}) -> void:
	var e: BellWarden = actor
	_time = 0.0
	_swung = false
	e.face_player()
	e.velocity.x = 0.0
	e.pose(&"swing", 0)
	e.set_color(BellWarden.WARN)


func exit() -> void:
	var e: BellWarden = actor
	e.hitbox.deactivate()
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: BellWarden = actor
	_time += delta
	var windup := e.telegraph_time / e.tempo()
	var hit_end := windup + e.strike_time
	if not _swung and _time >= windup:
		_swung = true
		e.set_color(e.normal_color())
		e.pose(&"swing", 1)  # bell out in front
		e.velocity.x = e.facing() * e.lunge_speed
		e.hitbox.activate(e.attack_damage)
		Sfx.play(e, Sfx.ATTACK_SWING, 0.8)
	elif _swung and _time >= hit_end and e.hitbox.is_active():
		e.hitbox.deactivate()
		e.pose(&"swing", 2)  # follow-through, bell low
	elif _time >= hit_end + e.recover_time / e.tempo():
		machine.change_to(&"Stalk")
		return
	elif _time >= hit_end + 0.25:
		e.pose(&"swing", 3)  # straightening up
	e.brake(delta)
	e.apply_gravity(delta)
	e.move_and_slide()
