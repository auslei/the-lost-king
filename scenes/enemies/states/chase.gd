extends State
## Runs at the player. Close enough → Attack. Too far (or player dead) → Patrol.
## Mobs that have a "Leap" or a "Throw" state use it when that state says it makes sense.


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
	if e.holds_back():
		e.sprite.pause()  # he stands still behind his shield
		e.velocity.x = 0.0
		e.apply_gravity(delta)
		e.move_and_slide()
		return
	if not e.sprite.is_playing():
		e.sprite.play()
	for move: StringName in [&"Leap", &"Throw"]:
		if machine.has_node(NodePath(move)) and machine.get_node(NodePath(move)).wants_to_start():
			machine.change_to(move)
			return
	if e.distance_to_player() <= e.attack_range and e.is_on_floor():
		machine.change_to(&"Attack")
		return
	e.velocity.x = move_toward(e.velocity.x, e.facing() * e.chase_speed, 600.0 * delta)
	e.keep_off_ledges()  # wait at the edge rather than fall in
	e.apply_gravity(delta)
	e.move_and_slide()
