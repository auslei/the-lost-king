extends "res://scenes/enemies/states/melee_attack.gd"
## The Deserter's spear thrust ("Attack"). Same three phases and timings as the
## normal melee attack (wind-up → strike → recover, see melee_attack.gd); this
## adds the pictures: one frame of the "attack" animation per phase.
## msg["step_in"] (s): the wind-up lasts that much longer, and he first walks up to the
## knight. He does that when he strikes back after a parry.

## Which frame of the "attack" animation shows in each phase
## (frame 0, the guard pose, is not used here).
const FRAME := {Phase.WINDUP: 1, Phase.STRIKE: 2, Phase.RECOVER: 3}


func enter(msg := {}) -> void:
	super(msg)
	_time = -msg.get("step_in", 0.0)  # below 0 = the extra steps, before the normal wind-up
	var e: Enemy = actor
	e.sprite.animation = &"attack"  # picked, not played: we choose the frames ourselves
	e.sprite.frame = FRAME[_phase]


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	if _time < 0.0 and e.distance_to_player() > e.attack_range:
		e.velocity.x = e.facing() * e.chase_speed * 1.5  # (super stops him at a ledge)
	super(delta)
	if machine.current == self:  # super may have just left for "Chase"
		actor.sprite.frame = FRAME[_phase]
