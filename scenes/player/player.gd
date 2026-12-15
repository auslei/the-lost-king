class_name Player
extends CharacterBody2D
## The knight. M1: run and jump. Combat states arrive in M2.
##
## Every @export number shows up in the Inspector, so you can tune the feel
## without touching code. Distances are in pixels, times in seconds.

@export_group("Run")
@export var run_speed := 130.0
## How quickly we reach full speed (pixels per second, per second).
@export var acceleration := 1200.0
## How quickly we stop when no direction is held.
@export var friction := 1600.0

@export_group("Jump")
## Height of a full jump (button held). One tile = 16 px.
@export var jump_height := 72.0
## Seconds to reach the top of a full jump.
@export var jump_time_to_peak := 0.38
## Falling pulls harder than rising: feels snappy, not floaty.
@export var fall_gravity_multiplier := 1.6
## Letting go of jump early multiplies upward speed by this (short hop).
@export var jump_cut_multiplier := 0.45
## You can still jump this long after walking off a ledge ("coyote time").
@export var coyote_time := 0.1
## A jump pressed this long before landing still happens ("jump buffer").
@export var jump_buffer_time := 0.12
@export var max_fall_speed := 420.0

## Body holds everything that flips when we turn around (sprite, later the sword hitbox).
@onready var body: Node2D = $Body
@onready var sprite: AnimatedSprite2D = $Body/Sprite

var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0


## Physics: start speed and gravity worked out from height and time,
## so you only tune the two numbers that matter to a player.
func jump_velocity() -> float:
	return -2.0 * jump_height / jump_time_to_peak


func rise_gravity() -> float:
	return 2.0 * jump_height / (jump_time_to_peak * jump_time_to_peak)


## Godot calls this 60 times a second, in step with the physics engine.
func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")  # -1, 0 or +1 (or in between on a stick)
	_apply_gravity(delta)
	_handle_jump(delta)
	_handle_run(direction, delta)
	move_and_slide()  # Godot moves us by `velocity` and stops us at walls and floors.
	_update_facing(direction)
	_update_animation()


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var g := rise_gravity()
	if velocity.y > 0.0:  # in Godot, +y points DOWN, so > 0 means falling
		g *= fall_gravity_multiplier
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)


func _handle_jump(delta: float) -> void:
	# Coyote timer: refilled while standing, counts down once we leave the ground.
	_coyote_timer = coyote_time if is_on_floor() else _coyote_timer - delta
	# Jump buffer: remembers a recent press for a short moment.
	_jump_buffer_timer = jump_buffer_time if Input.is_action_just_pressed("jump") else _jump_buffer_timer - delta

	var can_jump := is_on_floor() or _coyote_timer > 0.0
	if _jump_buffer_timer > 0.0 and can_jump:
		velocity.y = jump_velocity()
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


func _handle_run(direction: float, delta: float) -> void:
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * run_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func _update_facing(direction: float) -> void:
	if direction != 0.0:
		body.scale.x = signf(direction)  # 1 = facing right, -1 = mirrored to face left


func _update_animation() -> void:
	var anim := "idle"
	if not is_on_floor():
		anim = "jump" if velocity.y < 0.0 else "fall"
	elif absf(velocity.x) > 10.0:
		anim = "run"
	if sprite.animation != anim:
		sprite.play(anim)
