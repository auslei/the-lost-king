extends State
## The Rock Hurler's answer to a knight who gets close: a two-handed shove.
##   WIND-UP (arms pulled back + red glow, `windup_time`) — your cue
##   → SHOVE (hitbox on for `shove_time`: little damage, but it throws you far back)
##   → RECOVER (`recover_time`: open to punishment), then back to "Watch".
## It can be blocked (no throw-back then) and parried like any melee hit.

@export var damage := 6.0
@export var windup_time := 0.45
@export var shove_time := 0.2
@export var recover_time := 0.7
## How fast the knight is thrown back (px/s), and how high (px/s).
@export var throw_back := 320.0
@export var throw_up := 150.0

const WARN := Color(1.0, 0.35, 0.35)

enum Phase { WINDUP, SHOVE, RECOVER }
var _phase := Phase.WINDUP
var _time := 0.0


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_phase = Phase.WINDUP
	_time = 0.0
	e.face_player()
	e.sprite.play(&"shove_windup")
	e.set_color(WARN)
	e.hitbox.landed.connect(_on_landed)


func exit() -> void:
	var e: Enemy = actor
	e.hitbox.landed.disconnect(_on_landed)
	e.hitbox.deactivate()
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	match _phase:
		Phase.WINDUP:
			if _time >= windup_time:
				_phase = Phase.SHOVE
				_time = 0.0
				e.set_color(e.normal_color())
				e.sprite.play(&"shove")
				e.hitbox.activate(damage)
				Sfx.play(e, Sfx.ATTACK_SWING, 0.9)
		Phase.SHOVE:
			if _time >= shove_time:
				_phase = Phase.RECOVER
				_time = 0.0
				e.hitbox.deactivate()
		Phase.RECOVER:
			if _time >= recover_time:
				machine.change_to(&"Watch")
				return
	e.velocity.x = 0.0
	e.apply_gravity(delta)
	e.move_and_slide()


## The shove connected. A knight who took it (he is now in his "Hurt" state) is
## thrown far back; one who blocked it keeps his feet.
func _on_landed(hurtbox: Hurtbox) -> void:
	var e: Enemy = actor
	var target := hurtbox.owner as Player
	if target and target.machine.is_in(&"Hurt"):
		target.velocity = Vector2(e.facing() * throw_back, -throw_up)
