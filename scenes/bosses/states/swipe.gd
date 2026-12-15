extends State
## Claw combo: wind-up (red) → swipe → short gap → second swipe → recover.
## Block both, parry one, or roll away after the first.

var _time := 0.0
var _swipes := 0


func enter(_msg := {}) -> void:
	var e: Hellcat = actor
	_time = 0.0
	_swipes = 0
	e.face_player()
	e.velocity.x = 0.0
	e.pose(1)
	e.set_color(Hellcat.WARN)


func exit() -> void:
	var e: Hellcat = actor
	e.hitbox.deactivate()
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: Hellcat = actor
	_time += delta
	var t := e.tempo()
	var first := e.telegraph_time / t
	var hit := e.swipe_hit_time
	var second := first + hit + e.swipe_gap / t
	if _swipes == 0 and _time >= first:
		_swipe(e)
	elif _swipes == 1 and _time >= second:
		_swipe(e)
	if _time >= first + hit and _swipes == 1 and _time < second:
		e.hitbox.deactivate()
	if _swipes == 2 and _time >= second + hit:
		e.hitbox.deactivate()
		if _time >= second + hit + e.recover_time / t:
			machine.change_to(&"Stalk")
	e.brake(delta)
	e.apply_gravity(delta)
	e.move_and_slide()


func _swipe(e: Hellcat) -> void:
	_swipes += 1
	e.set_color(e.normal_color())
	e.pose(2 if _swipes == 1 else 3)
	e.velocity.x = e.facing() * e.lunge_speed
	e.hitbox.activate(e.attack_damage)
