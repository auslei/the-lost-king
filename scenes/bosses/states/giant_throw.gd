extends State
## Lifts a boulder (red wind-up) → lobs it in an arc to where the knight stands right now
## → watches it land, then goes on. Walk on, roll or block; a parry sends it back,
## and because he stands there watching, it hits him.

## Where the boulder is in the "lift" picture, relative to his feet (facing right).
const HANDS := Vector2(-5, -108)
## Aimed this far above the knight's feet (px): at his body, not his toes.
const AIM_HEIGHT := 16.0
const ROCK := preload("res://scenes/bosses/boulder.tscn")
const HurlerThrow := preload("res://scenes/enemies/states/throw.gd")  # for its arc sum

var _time := 0.0
var _thrown := false
var _boulder: Rock


func enter(_msg := {}) -> void:
	var e: HornedGiant = actor
	_time = 0.0
	_thrown = false
	_boulder = null
	e.face_player()
	e.velocity.x = 0.0
	e.sprite.play(&"lift")
	e.set_color(HornedGiant.WARN)


func exit() -> void:
	var e: HornedGiant = actor
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: HornedGiant = actor
	_time += delta
	e.apply_gravity(delta)
	e.move_and_slide()
	if not _thrown:
		if _time >= e.throw_windup / e.tempo():
			_thrown = true
			_time = 0.0
			_throw(e)
		return
	var landed := not is_instance_valid(_boulder)
	if (landed and _time >= e.throw_recover / e.tempo()) or _time >= e.throw_watch_time:
		machine.change_to(&"Stalk")


func _throw(e: HornedGiant) -> void:
	e.set_color(e.normal_color())
	e.face_player()
	e.sprite.play(&"thrown")
	var p := e.player()
	if p == null:
		return
	var from := e.global_position + Vector2(HANDS.x * e.facing(), HANDS.y)
	var to := p.global_position + Vector2(0, -AIM_HEIGHT)
	_boulder = ROCK.instantiate()
	_boulder.scale = Vector2.ONE * e.boulder_scale
	_boulder.setup(from, HurlerThrow.arc(from, to, _boulder.gravity, e.boulder_flight_time), e.boulder_damage)
	e.get_parent().add_child(_boulder)
	e.died.connect(_boulder.queue_free)  # it must not hurt the knight after he is beaten
	Sfx.play(e, Sfx.THROW, 0.7)
