extends State
## Between moves: walk slowly toward the player, wait out the cooldown, then pick a move:
##   phase 2, a toll is ready  → Toll (always when you are far; sometimes when close)
##   very close                → Slam (sometimes) or Swing
##   within swing reach        → Swing
##   farther                   → keep walking

var _wait := 0.0


func enter(_msg := {}) -> void:
	var e: BellWarden = actor
	_wait = e.move_cooldown / e.tempo()
	e.sprite.play(&"walk")
	e.sprite.speed_scale = e.tempo()


func exit() -> void:
	var e: BellWarden = actor
	e.sprite.speed_scale = 1.0


func physics_update(delta: float) -> void:
	var e: BellWarden = actor
	e.apply_gravity(delta)
	if not e.player_alive():
		e.brake(delta)
		e.move_and_slide()
		return
	e.face_player()
	var dist := e.distance_to_player()
	# Walk until he is close enough to slam.
	e.velocity.x = 0.0 if dist <= e.slam_range else e.facing() * e.chase_speed * e.tempo()
	e.keep_off_ledges()
	e.move_and_slide()
	e.toll_wait -= delta
	_wait -= delta
	if _wait > 0.0:
		return
	var close := dist <= e.attack_range
	if e.phase == 2 and e.toll_wait <= 0.0 and (not close or e.roll(e.toll_chance)):
		machine.change_to(&"Toll")
	elif dist <= e.slam_range and e.roll(e.slam_chance):
		machine.change_to(&"Slam")
	elif close:
		machine.change_to(&"Swing")
