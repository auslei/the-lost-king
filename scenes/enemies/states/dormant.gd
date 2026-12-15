extends State
## Buried in the ground, invisible and untouchable, until the player comes close.
## Then it claws its way out ("rise" animation) and gives chase.

@export var wake_range := 90.0

var _rising := false


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_rising = false
	e.hurtbox.invincible = true
	e.sprite.play(&"rise")
	e.sprite.pause()
	e.sprite.frame = 0  # just a mound of dirt


func exit() -> void:
	var e: Enemy = actor
	e.hurtbox.invincible = false
	e.set_solid(e.solid)


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	e.apply_gravity(delta)
	e.move_and_slide()
	if not _rising and e.player_alive() and e.distance_to_player() <= wake_range:
		_rising = true
		e.face_player()
		e.sprite.play(&"rise")
		Sfx.play(e, Sfx.RISE)
		e.sprite.animation_finished.connect(_on_risen, CONNECT_ONE_SHOT)


func _on_risen() -> void:
	machine.change_to(&"Chase")
