extends "res://scenes/enemies/states/swoop.gd"
## The Carrion Crow's attack ("Swoop"). It works exactly like the Fire Skull's
## swoop (a warning, then a straight dive at where you stand, see swoop.gd);
## this only swaps the fiery glow for the crow's own warning: it caws, wings up,
## tinted red. After the dive it flies back up ("Hover").

## Pitch of the caw (1 = as recorded; higher = a smaller, shriller bird).
@export var caw_pitch := 1.0

const WARN := Color(1.0, 0.35, 0.35)  # the same red as other mobs' wind-ups


func enter(msg := {}) -> void:
	super(msg)
	var e: Enemy = actor
	e.set_color(WARN)
	e.sprite.play(&"caw")
	Sfx.play(e, Sfx.CAW, caw_pitch)


## Wings, not the fire skull's ghostly rush: a plain whoosh.
func _launch_sound() -> AudioStream:
	return Sfx.ATTACK


func _launch(e: Enemy) -> void:
	super(e)
	e.sprite.play(&"dive")
