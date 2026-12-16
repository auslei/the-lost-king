extends State
## Runs at the player. Close enough → Attack. Too far (or player dead) → Patrol.


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	e.set_color(e.normal_color())
	# Mobs with a "run" animation (the Hell Hound) use it here; others walk.
	e.sprite.play(&"run" if e.sprite.sprite_frames.has_animation(&"run") else &"walk")


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	if not e.player_alive() or e.distance_to_player() > e.lose_range:
		machine.change_to(&"Patrol")
		return
	e.face_player()
	if e.distance_to_player() <= e.attack_range and e.is_on_floor():
		machine.change_to(&"Attack")
		return
	e.velocity.x = move_toward(e.velocity.x, e.facing() * e.chase_speed, 600.0 * delta)
	e.keep_off_ledges()  # wait at the edge rather than fall in
	e.apply_gravity(delta)
	e.move_and_slide()
