extends State
## Crouch (red) → leap at where the player stands → claws out while flying → land → recover.
## Roll through it, or step back so it lands short.

var _time := 0.0
var _stage := ""  # "windup", "air", "recover"


func enter(_msg := {}) -> void:
	var e: Hellcat = actor
	_time = 0.0
	_stage = "windup"
	e.face_player()
	e.pose(0)
	e.set_color(Hellcat.WARN)
	e.velocity.x = 0.0


func exit() -> void:
	var e: Hellcat = actor
	e.hitbox.deactivate()
	e.crouch(0.0)
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: Hellcat = actor
	_time += delta
	e.apply_gravity(delta)
	match _stage:
		"windup":
			e.brake(delta)
			e.crouch(0.2 * minf(_time / (e.telegraph_time / e.tempo()), 1.0))
			if _time >= e.telegraph_time / e.tempo():
				_leap(e)
		"air":
			if e.is_on_floor() and _time > 0.1:
				_stage = "recover"
				_time = 0.0
				e.velocity.x = 0.0
				Spark.spawn(e, Vector2(e.facing() * 20, -4), Color(1.0, 0.6, 0.4), 12.0)
		"recover":
			if _time >= 0.1:
				e.hitbox.deactivate()
			if _time >= e.recover_time / e.tempo():
				machine.change_to(&"Stalk")
	e.move_and_slide()


func _leap(e: Hellcat) -> void:
	_stage = "air"
	_time = 0.0
	e.crouch(0.0)
	e.set_color(e.normal_color())
	e.pose(2)
	var target := e.player()
	var dx := 0.0 if target == null else target.global_position.x - e.global_position.x
	# Up and back down takes 2 × jump speed ÷ gravity seconds; cover dx in that time.
	var air_time := 2.0 * e.pounce_jump_speed / Enemy.GRAVITY
	e.velocity = Vector2(clampf(dx / air_time, -420.0, 420.0), -e.pounce_jump_speed)
	e.hitbox.activate(e.pounce_damage)
