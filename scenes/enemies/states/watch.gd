extends State
## The Rock Hurler's resting state. It never walks: it stands on its spot, and once
## it sees the knight (the enemy's `detect_range` and `detect_height`) it turns to
## face him and picks an attack:
##   close (within the enemy's `attack_range`) → "Shove"
##   further away                              → "Throw"


## The knight counts as "on its level" within this many px up or down.
const SHOVE_HEIGHT := 40.0

func enter(_msg := {}) -> void:
	var e: Enemy = actor
	e.set_color(e.normal_color())
	e.sprite.play(&"idle")


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	if e.can_see_player():
		e.face_player()
		if e.is_on_floor():
			# Shove only a knight who is close AND on its own level; one above or below gets a rock.
			var level_with := absf(e.player().global_position.y - e.global_position.y) <= SHOVE_HEIGHT
			machine.change_to(&"Shove" if level_with and e.distance_to_player() <= e.attack_range else &"Throw")
			return
	# Rooted to the spot: it never walks off a ledge.
	e.velocity.x = 0.0
	e.apply_gravity(delta)
	e.move_and_slide()
