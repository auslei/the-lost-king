extends State
## Holding block. Walk slowly without turning around (so you keep facing the enemy).
## Hits from the front cost stamina instead of most of your health.
## Out of stamina → guard break: you're stunned for a while.

const TINT := Color(0.7, 0.8, 1.0)


func enter(_msg := {}) -> void:
	var p: Player = actor
	p.play_anim(&"block")
	p.sprite.modulate = TINT
	p.stamina.regen_multiplier = p.block_regen_multiplier


func exit() -> void:
	var p: Player = actor
	p.sprite.modulate = Color.WHITE
	p.stamina.regen_multiplier = 1.0


func physics_update(delta: float) -> void:
	var p: Player = actor
	if not Input.is_action_pressed("block"):
		machine.change_to(&"Move")
		return
	if Input.is_action_just_pressed("dodge") and p.stamina.try_spend(p.roll_stamina):
		machine.change_to(&"Roll")
		return
	if Input.is_action_just_pressed("parry") and p.stamina.try_spend(p.parry_stamina):
		machine.change_to(&"Parry")
		return
	var direction := p.input_direction()
	p.velocity.x = move_toward(p.velocity.x, direction * p.block_walk_speed, p.acceleration * delta)
	p.apply_gravity(delta)
	p.move_and_slide()


## Called by Player when a hit lands. Return true = "I dealt with it".
func on_hit(hit: Hitbox) -> bool:
	var p: Player = actor
	if not p.is_facing(hit.global_position):
		return false  # hit in the back: block doesn't help
	var cost := hit.damage * p.block_stamina_per_damage
	var guard_holds := p.stamina.current >= cost
	p.stamina.try_spend(cost)
	p.health.take_damage(hit.damage * p.block_damage_taken)
	if guard_holds:
		p.velocity.x = -p.facing() * 60.0  # small push back
		PopupText.spawn(p, "BLOCK", Color(0.7, 0.8, 1.0))
	else:
		PopupText.spawn(p, "GUARD BREAK", Color(1, 0.4, 0.3), Vector2(-24, -60))
		machine.change_to(&"Hurt", {"from": hit.global_position, "time": p.guard_break_time})
	return true
