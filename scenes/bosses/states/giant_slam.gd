extends State
## Both fists overhead (red, a long wind-up) → smashed down just in front of him →
## he stays bent over for a while (wide open). Heavy, but short: step back, then punish.
## (Rockfall is this same move with rocks added: see giant_rockfall.gd.)

var _time := 0.0
var _slammed := false


func enter(_msg := {}) -> void:
	var e: HornedGiant = actor
	_time = 0.0
	_slammed = false
	e.face_player()
	e.velocity.x = 0.0
	e.sprite.play(&"fists_up")
	e.set_color(HornedGiant.WARN)


func exit() -> void:
	var e: HornedGiant = actor
	e.slam_hitbox.deactivate()
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: HornedGiant = actor
	_time += delta
	var windup := e.slam_windup / e.tempo()
	e.apply_gravity(delta)
	e.move_and_slide()
	if not _slammed and _time >= windup:
		_slammed = true
		e.set_color(e.normal_color())
		e.sprite.play(&"fists_down")
		e.slam_hitbox.activate(e.slam_damage)
		Sfx.play(e, Sfx.IMPACT, 0.7)
		Spark.spawn(e, Vector2(e.facing() * 32.0, -4.0), Color(0.9, 0.8, 0.65), 22.0)
		_landed(e)
	elif _slammed and _time >= windup + e.slam_hit_time:
		e.slam_hitbox.deactivate()
		if _time >= windup + e.slam_hit_time + e.slam_recover / e.tempo():
			machine.change_to(&"Stalk")


## The fists have just hit the ground. Rockfall adds its rocks here.
func _landed(_e: HornedGiant) -> void:
	pass
