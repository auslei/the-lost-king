extends State
## Free movement: idle, run, jump, fall. Starts attacks, skills, rolls, blocks,
## potion drinks, ladder climbs; switches weapons and potions.


## The frames of the 8-frame run where a foot hits the ground. (Belongs to the run art:
## re-check it if the run sheet is redrawn.)
const STEP_FRAMES := [1, 5]
var _last_step_frame := -1


func physics_update(delta: float) -> void:
	var p: Player = actor
	# Up at a ladder (or Down on its top) grabs it.
	var ladder := Ladder.grabbable(p)
	if ladder:
		machine.change_to(&"Climb", {"ladder": ladder})
		return
	var direction := p.input_direction()
	p.apply_gravity(delta)
	p.handle_jump(delta)
	p.handle_run(direction, delta)
	p.move_and_slide()  # Godot moves us by `velocity` and stops us at walls and floors.
	p.update_facing(direction)
	_update_animation(p)

	# Actions use *remembered* presses (input buffer), so a press made slightly
	# early — during a swing, a stagger, or just before landing — still happens.
	# try_spend() says no when the stamina bar is empty.
	if p.buffered("attack_light"):
		p.consume("attack_light")
		if p.stamina.try_spend(p.light_stamina):
			machine.change_to(&"Attack", {"heavy": false})
	elif p.buffered("attack_heavy"):
		p.consume("attack_heavy")
		if p.stamina.try_spend(p.heavy_stamina):
			machine.change_to(&"Attack", {"heavy": true})
	elif p.is_on_floor() and p.buffered("weapon_skill"):
		p.consume("weapon_skill")
		if p.focus.try_spend(p.weapon().skill_focus_cost):  # refused = bar too low
			machine.change_to(&"Skill")
	elif p.is_on_floor() and p.buffered("dodge"):  # in the air, the press waits for landing
		p.consume("dodge")
		if p.stamina.try_spend(p.roll_stamina):
			machine.change_to(&"Roll")
	elif p.is_on_floor() and Input.is_action_pressed("block"):
		machine.change_to(&"Block")
	elif p.is_on_floor() and p.buffered("drink"):  # like rolling: waits for landing
		p.consume("drink")
		var kind := GameState.selected_potion
		if not p.potion_needed(kind):
			p.potion_refused.emit()  # already full: don't waste it
		elif GameState.use_potion(kind):
			machine.change_to(&"Drink", {"kind": kind})
		else:
			p.potion_refused.emit()
	elif p.buffered("swap_potion"):
		p.consume("swap_potion")
		GameState.swap_potion()
	elif p.buffered("switch_weapon"):
		p.consume("switch_weapon")
		p.arsenal.switch_next()  # only while free: no swapping mid-swing
		p.combo_time_left = 0.0  # a combo belongs to the weapon that started it


func _update_animation(p: Player) -> void:
	var anim := &"idle"
	if not p.is_on_floor():
		anim = &"jump" if p.velocity.y < 0.0 else &"fall"
	elif absf(p.velocity.x) > 10.0:
		anim = &"run"
	if p.sprite.animation != anim:
		p.play_anim(anim)
		_last_step_frame = -1
	# Footsteps: a soft thud on the two run frames where a boot lands.
	if anim == &"run" and p.sprite.frame in STEP_FRAMES and p.sprite.frame != _last_step_frame:
		Sfx.play(p, Sfx.STEP)
	_last_step_frame = p.sprite.frame
