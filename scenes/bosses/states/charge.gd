extends State
## Phase 2 only. Long crouch (red) → dash across the room, claws out, leaving
## patches of fire behind → stops at a wall or after charge_distance → recover.
## Jump over it or roll through it; then mind the fire.

var _time := 0.0
var _running := false
var _start_x := 0.0
var _last_fire_x := 0.0


func enter(_msg := {}) -> void:
	var e: Hellcat = actor
	_time = 0.0
	_running = false
	e.face_player()
	e.velocity.x = 0.0
	e.pose(0)
	e.set_color(Hellcat.WARN)


func exit() -> void:
	var e: Hellcat = actor
	e.hitbox.deactivate()
	e.crouch(0.0)
	e.sprite.speed_scale = 1.0
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: Hellcat = actor
	_time += delta
	e.apply_gravity(delta)
	if not _running:
		e.brake(delta)
		var windup := e.telegraph_time * 1.2 / e.tempo()
		e.crouch(0.25 * minf(_time / windup, 1.0))
		if _time >= windup:
			_running = true
			_start_x = e.global_position.x
			_last_fire_x = _start_x
			e.crouch(0.0)
			e.set_color(e.normal_color())
			e.sprite.play(&"run")
			e.sprite.speed_scale = 2.0
			e.hitbox.activate(e.charge_damage)
		e.move_and_slide()
		return
	e.velocity.x = e.facing() * e.charge_speed
	e.move_and_slide()
	var x := e.global_position.x
	if absf(x - _last_fire_x) >= e.fire_spacing:
		_last_fire_x = x
		FireTrail.spawn(e.get_parent(), Vector2(x, e.global_position.y), e.fire_damage, e.fire_life, e.fire_tick)
	if e.is_on_wall() or absf(x - _start_x) >= e.charge_distance:
		machine.change_to(&"Stalk")
