extends State
## The Hell Beast's whole brain. It never walks: it stands on its spot and,
## once it sees the player, keeps facing them and repeats:
##   BREATH (breath animation + red glow, the enemy's `telegraph_time`) — your cue
##   → SPIT (`fireball_count` fireballs, `fireball_gap` s apart, flying straight
##     ahead; each does the enemy's `attack_damage`)
##   → REST (`recover_time`) → BREATH again ...
## Fireballs can be blocked, parried back at it, rolled through or jumped over.

## How many fireballs per breath (1-3 feels fair).
@export var fireball_count := 3
## Seconds between fireballs in one volley.
@export var fireball_gap := 0.3
## How fast the fireballs fly (px/s).
@export var fireball_speed := 130.0
## Where the mouth is (fireballs start here), relative to the beast's feet (facing right).
@export var mouth := Vector2(20, -24)

const WARN := Color(1.0, 0.35, 0.35)
const FIREBALL := preload("res://scenes/enemies/fireball.tscn")


enum Phase { WATCH, BREATH, SPIT, REST }
var _phase := Phase.WATCH
var _time := 0.0
var _shots_left := 0


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_watch(e)


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	match _phase:
		Phase.WATCH:
			if e.can_see_player():
				_phase = Phase.BREATH
				_time = 0.0
				e.face_player()
				e.set_color(WARN)
				e.sprite.play(&"breath")
		Phase.BREATH:
			if _time >= e.telegraph_time:
				_phase = Phase.SPIT
				_time = fireball_gap  # first shot right away
				_shots_left = fireball_count
				e.set_color(e.normal_color())
		Phase.SPIT:
			if _time >= fireball_gap:
				_time = 0.0
				_spit(e)
				_shots_left -= 1
				if _shots_left <= 0:
					_phase = Phase.REST
					e.sprite.play(&"idle")
		Phase.REST:
			if _time >= e.recover_time:
				_watch(e)
	# Rooted to the spot: hits don't knock it back, it never walks off a ledge.
	e.velocity.x = 0.0
	e.apply_gravity(delta)
	e.move_and_slide()


func _watch(e: Enemy) -> void:
	_phase = Phase.WATCH
	_time = 0.0
	e.set_color(e.normal_color())
	e.sprite.play(&"idle")


func _spit(e: Enemy) -> void:
	var ball: Orb = FIREBALL.instantiate()
	var from := e.global_position + Vector2(mouth.x * e.facing(), mouth.y)
	ball.setup(from, Vector2(e.facing() * fireball_speed, 0.0), e.attack_damage)
	e.get_parent().add_child(ball)
	Sfx.play(e, Sfx.ATTACK, 0.6)
