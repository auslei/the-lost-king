extends State
## Free movement: idle, run, jump, fall. Starts attacks.


func physics_update(delta: float) -> void:
	var p: Player = actor
	var direction := p.input_direction()
	p.apply_gravity(delta)
	p.handle_jump(delta)
	p.handle_run(direction, delta)
	p.move_and_slide()  # Godot moves us by `velocity` and stops us at walls and floors.
	p.update_facing(direction)
	_update_animation(p)

	# Actions that need stamina. try_spend() says no when the bar is empty.
	if Input.is_action_just_pressed("attack_light") and p.stamina.try_spend(p.light_stamina):
		machine.change_to(&"Attack", {"heavy": false})
	elif Input.is_action_just_pressed("attack_heavy") and p.stamina.try_spend(p.heavy_stamina):
		machine.change_to(&"Attack", {"heavy": true})
	elif Input.is_action_just_pressed("parry") and p.stamina.try_spend(p.parry_stamina):
		machine.change_to(&"Parry")
	elif p.is_on_floor() and Input.is_action_just_pressed("dodge") and p.stamina.try_spend(p.roll_stamina):
		machine.change_to(&"Roll")
	elif p.is_on_floor() and Input.is_action_pressed("block"):
		machine.change_to(&"Block")


func _update_animation(p: Player) -> void:
	var anim := &"idle"
	if not p.is_on_floor():
		anim = &"jump" if p.velocity.y < 0.0 else &"fall"
	elif absf(p.velocity.x) > 10.0:
		anim = &"run"
	if p.sprite.animation != anim:
		p.play_anim(anim)
