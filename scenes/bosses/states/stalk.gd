extends State
## Between moves: walk toward the player, wait out the cooldown, then pick a move:
##   close        → Swipe
##   far          → Pounce (or, in phase 2, sometimes Charge)

var _wait := 0.0


func enter(_msg := {}) -> void:
	var e: Hellcat = actor
	_wait = e.move_cooldown / e.tempo()
	e.crouch(0.0)
	e.sprite.play(&"run")
	e.sprite.speed_scale = e.tempo()


func exit() -> void:
	var e: Hellcat = actor
	e.sprite.speed_scale = 1.0


func physics_update(delta: float) -> void:
	var e: Hellcat = actor
	e.apply_gravity(delta)
	if not e.player_alive():
		e.velocity.x = move_toward(e.velocity.x, 0.0, 600.0 * delta)
		e.move_and_slide()
		return
	e.face_player()
	var dist := e.distance_to_player()
	var walk := 0.0 if dist <= e.attack_range else e.facing() * e.chase_speed * e.tempo()
	e.velocity.x = walk
	e.move_and_slide()
	_wait -= delta
	if _wait > 0.0:
		return
	if dist <= e.attack_range:
		machine.change_to(&"Swipe")
	elif dist >= e.pounce_min_range:
		if e.phase == 2 and e.roll(e.charge_chance):
			machine.change_to(&"Charge")
		else:
			machine.change_to(&"Pounce")
