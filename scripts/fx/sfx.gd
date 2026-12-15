class_name Sfx
## One-shot sound effects. Call without making an object:  Sfx.play(self, Sfx.JUMP)
## Each sound plays on the "SFX" audio bus, so its volume is set in one place
## (the Audio panel at the bottom of the editor).
## To change a sound, replace the file (or point the constant at a new one).

const ATTACK := preload("res://assets/audio/sfx/attack.ogg")
const HURT := preload("res://assets/audio/sfx/hurt.ogg")
const JUMP := preload("res://assets/audio/sfx/jump.ogg")
const KILL := preload("res://assets/audio/sfx/kill.ogg")
const RISE := preload("res://assets/audio/sfx/rise.ogg")

## How much the pitch wobbles at random (0.08 = ±8 %), so a sound played over
## and over doesn't sound robotic.
const PITCH_WOBBLE := 0.08


## Plays `sound` where `at` stands. `pitch` < 1 is deeper (heavy attack), > 1 higher.
## The player node goes on `at`'s parent, so the sound keeps playing even if `at`
## is freed right away (an enemy dying).
static func play(at: Node2D, sound: AudioStream, pitch := 1.0) -> void:
	var parent := at.get_parent()
	if parent == null:
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = sound
	p.bus = &"SFX"
	p.pitch_scale = pitch * randf_range(1.0 - PITCH_WOBBLE, 1.0 + PITCH_WOBBLE)
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.global_position = at.global_position
	p.play()
