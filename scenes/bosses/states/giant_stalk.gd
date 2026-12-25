extends State
## Between moves: walk toward the player, wait out the cooldown, then pick a move:
##   phase 2, rockfall ready → Rockfall
##   very close              → Slam
##   far                     → Throw or Charge (never the same one three times in a row)
##   in between              → keep walking; if you stay out of reach too long: Charge

var _wait := 0.0
## The last far move, and how many times in a row he has used it.
var _last_far := &""
var _in_a_row := 0


func enter(_msg := {}) -> void:
	var e: HornedGiant = actor
	_wait = e.move_cooldown / e.tempo()


func exit() -> void:
	var e: HornedGiant = actor
	e.sprite.speed_scale = 1.0


func physics_update(delta: float) -> void:
	var e: HornedGiant = actor
	e.apply_gravity(delta)
	if not e.player_alive():
		e.brake(delta)
		e.keep_off_ledges()
		e.move_and_slide()
		e.sprite.play(&"stand")
		return
	e.face_player()
	var dist := e.distance_to_player()
	e.velocity.x = 0.0 if dist <= e.slam_range else e.facing() * e.chase_speed * e.tempo()
	e.keep_off_ledges()
	e.sprite.play(&"stand" if e.velocity.x == 0.0 else &"walk")
	e.sprite.speed_scale = e.tempo()
	e.move_and_slide()
	e.rockfall_wait -= delta
	_wait -= delta
	if _wait > 0.0:
		return
	if e.phase == 2 and e.rockfall_wait <= 0.0:
		machine.change_to(&"Rockfall")
	elif dist <= e.slam_range:
		machine.change_to(&"Slam")
	elif dist >= e.far_range:
		machine.change_to(_pick_far(e))
	elif _wait <= -e.patience / e.tempo():
		machine.change_to(&"Charge")


func _pick_far(e: HornedGiant) -> StringName:
	var move := &"Throw" if e.roll(e.throw_chance) else &"Charge"
	if move == _last_far and _in_a_row >= 2:
		move = &"Charge" if move == &"Throw" else &"Throw"
	_in_a_row = _in_a_row + 1 if move == _last_far else 1
	_last_far = move
	return move
