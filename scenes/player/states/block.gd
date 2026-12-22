extends State
## Block / perfect block (parry), both on the same button.
##
##   HOLD block, then get hit       → BLOCK: chip damage, costs stamina.
##   PRESS block just before a hit  → PARRY: no damage, attacker stunned (riposte!).
##
## The parry window opens only on a fresh press, and not again until
## `parry_cooldown` has passed — so mashing the button doesn't work.
## While blocking you walk slowly and don't turn (you keep facing the enemy).

const TINT := Color(0.7, 0.8, 1.0)
const PARRY_COLOR := Color(1.0, 0.85, 0.3)

## Seconds since the parry window opened (INF = no window this time).
var _since_press := INF


func enter(_msg := {}) -> void:
	var p: Player = actor
	_since_press = INF
	_try_open_parry_window()
	p.play_anim(&"block")
	p.sprite.modulate = TINT
	p.stamina.regen_multiplier = p.block_regen_multiplier


func exit() -> void:
	var p: Player = actor
	p.sprite.modulate = Color.WHITE
	p.stamina.regen_multiplier = 1.0


## Opens the parry window on a fresh press (unless mashing). Checked on entering AND
## every frame: Godot can report "held" one frame before "just pressed".
func _try_open_parry_window() -> void:
	var p: Player = actor
	if Input.is_action_just_pressed("block") and p.parry_cooldown_left <= 0.0:
		_since_press = 0.0
		p.parry_cooldown_left = p.parry_cooldown


func in_parry_window() -> bool:
	var p: Player = actor
	return _since_press < p.parry_window


func physics_update(delta: float) -> void:
	var p: Player = actor
	_since_press += delta
	_try_open_parry_window()
	if not Input.is_action_pressed("block"):
		machine.change_to(&"Move")
		return
	if p.buffered("dodge"):
		p.consume("dodge")
		if p.stamina.try_spend(p.roll_stamina):
			machine.change_to(&"Roll")
			return
	if p.sprite.animation == &"parry" and not p.sprite.is_playing():
		p.play_anim(&"block")  # parry flick done: back to guard pose
	var direction := p.input_direction()
	p.velocity.x = move_toward(p.velocity.x, direction * p.block_walk_speed, p.acceleration * delta)
	p.apply_gravity(delta)
	p.move_and_slide()
	# Shuffle behind the shield while really walking: a direction held, feet on the
	# floor, and not pushing against a wall or a mob. Otherwise stand guard.
	var walking := direction != 0.0 and p.is_on_floor() and not p.is_on_wall()
	if walking and p.sprite.animation == &"block":
		p.sprite.play(&"block_walk")
	elif not walking and p.sprite.animation == &"block_walk":
		p.sprite.play(&"block")
		p.sprite.frame = p.sprite.sprite_frames.get_frame_count(&"block") - 1  # straight to full guard


## Called by Player when a hit lands. Return true = "I dealt with it".
func on_hit(hit: Hitbox) -> bool:
	var p: Player = actor
	if hit.unblockable or not p.is_facing(hit.global_position):
		return false  # hit in the back: no block, no parry
	if in_parry_window():
		_parry(p, hit)
	else:
		_block(p, hit)
	return true


func _parry(p: Player, hit: Hitbox) -> void:
	_since_press = INF  # one parry per press
	hit.deactivate()
	if hit.owner and hit.owner.has_method("on_parried"):
		hit.owner.on_parried()
	p.focus.gain(p.focus_per_parry)
	p.play_anim(&"parry")  # quick lance flick
	Sfx.play(p, Sfx.PARRY)
	Spark.spawn(p, Vector2(p.facing() * 16, -28), PARRY_COLOR, 16.0)
	PopupText.spawn(p, "PARRY", PARRY_COLOR)


func _block(p: Player, hit: Hitbox) -> void:
	var cost := hit.damage * p.block_stamina_per_damage
	var guard_holds := p.stamina.current >= cost
	p.stamina.try_spend(cost)
	p.health.take_damage(hit.damage * p.block_damage_taken)
	if guard_holds:
		p.velocity.x = -p.facing() * 60.0  # small push back
		Sfx.play(p, Sfx.BLOCK)
		Spark.spawn(p, Vector2(p.facing() * 12, -28), TINT, 8.0)
		PopupText.spawn(p, "BLOCK", TINT)
	else:
		PopupText.spawn(p, "GUARD BREAK", Color(1, 0.4, 0.3), Vector2(-24, -60))
		machine.change_to(&"Hurt", {"from": hit.global_position, "time": p.guard_break_time})
