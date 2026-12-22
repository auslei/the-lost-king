extends "res://scenes/enemies/states/swoop.gd"
## The Carrion Crow's attack ("Swoop"). It works exactly like the Fire Skull's
## swoop (a warning, then a straight dive at where you stand, see swoop.gd);
## this only swaps the fiery glow for the crow's own warning: it caws, wings up,
## tinted red. After the dive it flies back up ("Hover").

## Pitch of the caw (there is no crow sound yet: this is the hurt sound, played high).
@export var caw_pitch := 1.8

const WARN := Color(1.0, 0.35, 0.35)  # the same red as other mobs' wind-ups


func enter(msg := {}) -> void:
	super(msg)
	var e: Enemy = actor
	e.set_color(WARN)
	e.sprite.play(&"caw")
	Sfx.play(e, Sfx.HURT, caw_pitch)


func _launch(e: Enemy) -> void:
	super(e)
	e.sprite.play(&"dive")
