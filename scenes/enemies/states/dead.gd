extends State
## Death: switch off hitboxes, play the smoke puff, then remove the enemy.


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	e.velocity = Vector2.ZERO
	e.hurtbox.invincible = true
	e.set_solid(false)  # the smoke puff doesn't block you
	if e.hitbox:
		e.hitbox.deactivate()
	e.set_color(e.normal_color())
	e.sprite.play(&"death")
	e.sprite.animation_finished.connect(e.queue_free, CONNECT_ONE_SHOT)
