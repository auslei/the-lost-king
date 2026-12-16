extends State
## On a ladder (scenes/world/ladder.gd). Entered from Move with {"ladder": ladder}.
## Up / Down climb at `climb_speed`; left / right do nothing. No attacks, rolls
## or potions up here. Jump lets go with a small hop. Getting hit knocks you
## off (the Hurt state takes over).
## Reaching the top steps you off onto the floor there; reaching the ground
## (or the ladder's foot) puts you back in Move.
##
## The climb animation (seen from behind) steps one frame per rung (8 px) climbed,
## so the hands move only while you actually climb.

## Px climbed per "rung": the climbing animation steps one frame every this many px.
@export var rung := 8.0

var ladder: Ladder
var _climbed := 0.0


func enter(msg := {}) -> void:
	var p: Player = actor
	ladder = msg["ladder"]
	p.global_position.x = ladder.global_position.x  # snap onto the ladder
	p.velocity = Vector2.ZERO
	# Pass through one-way platforms both ways (the ladder's top is usually one).
	p.set_collision_mask_value(Player.PLATFORM_LAYER, false)
	p.play_anim(&"climb")
	p.sprite.pause()  # frames advance by distance climbed, not by time
	_climbed = 0.0


func exit() -> void:
	var p: Player = actor
	p.set_collision_mask_value(Player.PLATFORM_LAYER, true)
	p.sprite.play()  # un-pause, whatever plays next


func physics_update(delta: float) -> void:
	var p: Player = actor
	if not is_instance_valid(ladder):
		machine.change_to(&"Move")
		return
	if Input.is_action_just_pressed("jump"):
		p.velocity = Vector2(p.input_direction() * p.run_speed, p.jump_velocity() * p.ladder_hop)
		p.ladder_cooldown = p.ladder_regrab_time
		machine.change_to(&"Move")
		return

	var direction := Input.get_axis("move_up", "move_down")  # -1 up, +1 down
	p.velocity = Vector2(0.0, direction * p.climb_speed)
	p.move_and_slide()
	p.global_position.x = ladder.global_position.x

	_climbed += absf(direction * p.climb_speed * delta)
	if _climbed >= rung:
		_climbed -= rung
		p.sprite.frame = (p.sprite.frame + 1) % p.sprite.sprite_frames.get_frame_count(&"climb")

	var top := ladder.global_position.y
	if p.global_position.y <= top:
		# Feet at the top: step off onto the floor / platform up there.
		p.global_position.y = top
		p.velocity = Vector2.ZERO
		machine.change_to(&"Move")
	elif direction > 0.0 and (p.is_on_floor() or p.global_position.y >= ladder.bottom()):
		machine.change_to(&"Move")  # down on the ground (or off the ladder's foot)
