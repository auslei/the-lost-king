extends State
## The Rock Hurler's ranged attack:
##   WIND-UP (rock held high + red glow, the enemy's `telegraph_time`) — your cue
##   → THROW (one rock, lobbed in an arc to land where the knight stands right now;
##     it does the enemy's `attack_damage`)
##   → a pause (the enemy's `recover_time`) with the empty hand out, then back to "Watch".
## The rock is aimed when it leaves the hand, so walking on or rolling makes it miss.

## How long the rock is in the air (s). Longer = a higher, slower lob that is easier to dodge.
@export var flight_time := 0.9
## Where the throwing hand is (rocks start here), relative to its feet (facing right).
@export var hand := Vector2(-20, -68)
## The rock is aimed this far above the knight's feet (px): at his body, not his toes.
@export var aim_height := 16.0

const WARN := Color(1.0, 0.35, 0.35)
const ROCK := preload("res://scenes/enemies/rock.tscn")

var _time := 0.0
var _thrown := false


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_time = 0.0
	_thrown = false
	e.face_player()
	e.sprite.play(&"windup")
	e.set_color(WARN)


func exit() -> void:
	var e: Enemy = actor
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	if not _thrown and _time >= e.telegraph_time:
		_thrown = true
		_time = 0.0
		_throw(e)
	elif _thrown and _time >= e.recover_time:
		machine.change_to(&"Watch")
		return
	e.velocity.x = 0.0
	e.apply_gravity(delta)
	e.move_and_slide()


func _throw(e: Enemy) -> void:
	e.set_color(e.normal_color())
	e.sprite.play(&"throw")
	var p := e.player()
	if p == null:
		return
	e.face_player()
	var from := e.global_position + Vector2(hand.x * e.facing(), hand.y)
	var to := p.global_position + Vector2(0, -aim_height)
	var rock: Rock = ROCK.instantiate()
	rock.setup(from, arc(from, to, rock.gravity, flight_time), e.attack_damage)
	e.get_parent().add_child(rock)
	Sfx.play(e, Sfx.ATTACK, 0.5)


## The starting velocity that takes something from `from` to `to` in `time` seconds
## while `gravity` (px/s per second) pulls it down. School physics:
##   sideways: distance = speed × time
##   up/down:  distance = speed × time + ½ × gravity × time²
static func arc(from: Vector2, to: Vector2, gravity: float, time: float) -> Vector2:
	var d := to - from
	return Vector2(d.x / time, d.y / time - 0.5 * gravity * time)
