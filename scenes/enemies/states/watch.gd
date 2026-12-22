extends State
## The Rock Hurler's resting state. It never walks: it stands on its spot, and once
## it sees the knight (the enemy's `detect_range` and `detect_height`) it turns to
## face him and picks an attack:
##   close (within the enemy's `attack_range`) → "Shove"
##   further away                              → "Throw"


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	e.set_color(e.normal_color())
	e.sprite.play(&"idle")


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	if e.can_see_player():
		e.face_player()
		if e.is_on_floor():
			machine.change_to(&"Shove" if e.distance_to_player() <= e.attack_range else &"Throw")
			return
	# Rooted to the spot: it never walks off a ledge.
	e.velocity.x = 0.0
	e.apply_gravity(delta)
	e.move_and_slide()
