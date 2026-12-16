extends "res://scenes/enemies/states/stagger.gd"
## A flyer's stun ("Stagger"): a parry puts out the Fire Skull's flames and it
## drops to the ground, where you can hit it for a critical. Then it flies back up.
## Same as the normal stun, but it falls even though it's a flyer.
## While down it lands on one-way platforms too, and it never falls more than
## `max_fall` px: over a pit it hangs there stunned instead of dropping in.

## The furthest (px) it falls when knocked down. Over a pit it stops here.
@export var max_fall := 96.0

const PLATFORM_LAYER := 6
var _had_platforms := false
var _lowest_y := 0.0


func enter(msg := {}) -> void:
	super(msg)
	var e: Enemy = actor
	e.velocity.y = 0.0
	e.sprite.play(&"stunned")
	_lowest_y = e.global_position.y + max_fall
	# Flyers ignore platforms; while falling it should land on them.
	_had_platforms = e.get_collision_mask_value(PLATFORM_LAYER)
	e.set_collision_mask_value(PLATFORM_LAYER, true)


func exit() -> void:
	super()
	var e: Enemy = actor
	e.set_collision_mask_value(PLATFORM_LAYER, _had_platforms)


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time_left -= delta
	e.velocity.x = move_toward(e.velocity.x, 0.0, 300.0 * delta)
	e.velocity.y = minf(e.velocity.y + Enemy.GRAVITY * delta, 400.0)
	e.move_and_slide()
	if e.global_position.y >= _lowest_y:
		# Fell as far as it may: hover here (no floor near, e.g. over a pit).
		e.global_position.y = _lowest_y
		e.velocity.y = 0.0
	if _time_left <= 0.0:
		machine.change_to(e.engage_state)
