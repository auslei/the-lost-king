extends State
## Out of health. Falls to the floor and fades. The level decides what happens
## next (it listens to the Player's `died` signal) — in M6 that becomes
## "respawn at the last shrine".


func enter(_msg := {}) -> void:
	var p: Player = actor
	p.play_anim(&"death")
	Sfx.play(p, Sfx.DEATH)
	p.hurtbox.invincible = true
	p.velocity.x = 0.0
	var tween := p.create_tween()
	tween.tween_property(p.sprite, "modulate", Color(0.3, 0.1, 0.1, 0.0), 1.2)


func physics_update(delta: float) -> void:
	var p: Player = actor
	p.apply_gravity(delta)
	p.move_and_slide()
