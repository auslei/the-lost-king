extends "res://scenes/enemies/states/melee_attack.gd"
## The Deserter's spear thrust ("Attack"). Same three phases and timings as the
## normal melee attack (wind-up → strike → recover, see melee_attack.gd); this
## only adds the pictures: one frame of the "attack" animation per phase.

## Which frame of the "attack" animation shows in each phase
## (frame 0, the guard pose, is not used here).
const FRAME := {Phase.WINDUP: 1, Phase.STRIKE: 2, Phase.RECOVER: 3}


func enter(msg := {}) -> void:
	super(msg)
	var e: Enemy = actor
	e.sprite.animation = &"attack"  # picked, not played: we choose the frames ourselves
	e.sprite.frame = FRAME[_phase]


func physics_update(delta: float) -> void:
	super(delta)
	if machine.current == self:  # super may have just left for "Chase"
		actor.sprite.frame = FRAME[_phase]
