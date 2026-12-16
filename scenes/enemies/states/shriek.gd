extends State
## Dark Ghost's attack, in two phases:
##   WIND-UP (shriek animation, glows, `telegraph_time`) — your cue to roll or back off
##   BLAST   (a ring around it hurts for `blast_time`) — reaches `blast_radius` px
## Then it goes back to floating ("Idle"), where you can punish it.

## Seconds of warning before the blast.
@export var telegraph_time := 0.6
## Damage if the blast catches you.
@export var blast_damage := 20.0
## How far (px) from its middle the blast reaches.
@export var blast_radius := 52.0
## Seconds the blast stays dangerous.
@export var blast_time := 0.15

const WARN := Color(0.8, 1.4, 2.0)  # icy glow

enum Phase { WINDUP, BLAST }
var _phase := Phase.WINDUP
var _time := 0.0


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_phase = Phase.WINDUP
	_time = 0.0
	e.velocity = Vector2.ZERO
	e.sprite.visible = true
	e.hurtbox.invincible = false
	e.face_player()
	e.set_color(WARN)
	e.sprite.play(&"shriek")
	var shape: CircleShape2D = e.hitbox.get_node("Shape").shape  # one per ghost (local to scene)
	shape.radius = blast_radius


func exit() -> void:
	var e: Enemy = actor
	e.hitbox.deactivate()
	e.set_color(e.normal_color())


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	match _phase:
		Phase.WINDUP:
			if _time >= telegraph_time:
				_phase = Phase.BLAST
				_time = 0.0
				e.set_color(e.normal_color())
				e.hitbox.activate(blast_damage)
				Spark.spawn(e, Vector2.ZERO, WARN, blast_radius)
				Sfx.play(e, Sfx.RISE, 1.6)
		Phase.BLAST:
			if _time >= blast_time:
				machine.change_to(&"Idle")
