extends State
## Fire Skull's attack, in two phases:
##   FLARE (glows and pulses, `flare_time`) — your cue to roll, block or parry
##   DIVE  (hitbox on) — flies in a straight line at where you stood when it launched
## The dive ends when it hits something (you, your shield, the floor) or has
## flown `overshoot` px past its aim point. Then it drifts back up ("Hover").
## A parry knocks it out of the air (its "Stagger" state).

## Seconds of warning glow before it dives.
@export var flare_time := 0.5
## Damage if the dive hits you.
@export var swoop_damage := 16.0
## How fast (px/s) it dives.
@export var swoop_speed := 260.0
## It keeps flying this many px past the spot it aimed at.
@export var overshoot := 40.0
## Aims at this point on the player (relative to their feet): roughly the chest.
@export var aim_offset := Vector2(0, -20)

const FLARE := Color(2.2, 1.7, 0.9)

enum Phase { FLARE, DIVE }
var _phase := Phase.FLARE
var _time := 0.0
var _dir := Vector2.ZERO
var _travel_left := 0.0
var _pulse: Tween
var _rest_scale := Vector2.ONE  # the sprite's size in the scene (the flare swells from it)


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_phase = Phase.FLARE
	_time = 0.0
	e.velocity = Vector2.ZERO
	e.face_player()
	e.set_color(FLARE)
	_rest_scale = e.sprite.scale
	_pulse = e.create_tween().set_loops()  # the flame swells and shrinks
	_pulse.tween_property(e.sprite, "scale", _rest_scale * 1.2, 0.1)
	_pulse.tween_property(e.sprite, "scale", _rest_scale, 0.1)
	e.hitbox.landed.connect(_on_landed)


func exit() -> void:
	var e: Enemy = actor
	e.hitbox.deactivate()
	e.hitbox.landed.disconnect(_on_landed)
	if _pulse:
		_pulse.kill()
	e.sprite.scale = _rest_scale
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	match _phase:
		Phase.FLARE:
			if _time >= flare_time:
				_launch(e)
		Phase.DIVE:
			e.velocity = _dir * swoop_speed
			e.move_and_slide()
			_travel_left -= swoop_speed * delta
			if _travel_left <= 0.0 or e.get_slide_collision_count() > 0:
				machine.change_to(&"Hover")  # flew past, or hit the floor / a wall


func _launch(e: Enemy) -> void:
	_phase = Phase.DIVE
	_pulse.kill()
	e.sprite.scale = _rest_scale
	e.set_color(e.normal_color())
	var aim := e.global_position + Vector2(0, 1)  # no player: dive straight down
	if e.player_alive():
		aim = e.player().global_position + aim_offset
	_dir = (aim - e.global_position).normalized()
	_travel_left = e.global_position.distance_to(aim) + overshoot
	e.face(_dir.x)
	e.hitbox.activate(swoop_damage)
	Sfx.play(e, _launch_sound())


## The sound of the dive starting. Other divers (the crow) give their own.
func _launch_sound() -> AudioStream:
	return Sfx.SWOOP


## The dive hit you or your shield: it bounces off and flies back up.
## (A parry never gets here: it already switched us to "Stagger".)
func _on_landed(_hurtbox: Hurtbox) -> void:
	machine.change_to(&"Hover")
