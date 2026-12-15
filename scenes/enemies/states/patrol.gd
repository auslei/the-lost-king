extends State
## Walks back and forth around its home spot until it notices the player.

var _direction := 1.0


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	e.set_color(e.normal_color())
	e.sprite.play(&"walk")


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	if e.can_see_player():
		machine.change_to(&"Chase")
		return
	var offset := e.global_position.x - e.home_x
	if offset > e.patrol_distance:
		_direction = -1.0
	elif offset < -e.patrol_distance:
		_direction = 1.0
	e.face(_direction)
	e.velocity.x = _direction * e.patrol_speed
	var at_ledge := e.keep_off_ledges()
	e.apply_gravity(delta)
	e.move_and_slide()
	if at_ledge:
		# Move "home" so the whole patrol walk is on this side of the ledge;
		# otherwise the range check keeps pointing it back at the edge.
		e.home_x = e.global_position.x - _direction * e.patrol_distance
	if at_ledge or e.is_on_wall():
		_direction = -_direction
