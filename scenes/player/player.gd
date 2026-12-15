class_name Player
extends CharacterBody2D
## The knight.
##
## This script is a toolbox: movement helpers (gravity, jump, run) and what
## happens when we get hit. WHICH tools run each frame is decided by the
## current State in $StateMachine (Move, Attack, Roll, Block, Hurt, Dead).
##
## Every @export number shows up in the Inspector, so you can tune the feel
## without touching code. Distances are in pixels, times in seconds.

signal died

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

@export_group("Attacks")
## These move into weapon data files in M5; for now the knight has one lance.
@export var light_damage := 12.0
@export var light_stamina := 18.0
@export var heavy_damage := 30.0
@export var heavy_stamina := 32.0
## Heavy attack plays the same frames slower (0.6 = 60% speed): longer wind-up, more damage.
@export var heavy_anim_speed := 0.6
## Small forward step on the strike frame of a heavy attack.
@export var heavy_lunge_speed := 90.0

@export_group("Roll")
@export var roll_stamina := 20.0
@export var roll_speed := 210.0
@export var roll_time := 0.4
## Invincible between these two moments of the roll (seconds from its start).
## Rolling too early or too late still gets you hit: timing matters.
@export var roll_iframes_start := 0.03
@export var roll_iframes_end := 0.3

@export_group("Block")
## Fraction of damage that still gets through a block (0.2 = 20%).
@export var block_damage_taken := 0.2
## Stamina lost per point of blocked damage. Run out and your guard breaks.
@export var block_stamina_per_damage := 1.2
@export var block_walk_speed := 45.0
## Stamina refills slower while blocking (0.35 = 35% speed).
@export var block_regen_multiplier := 0.35
@export var guard_break_time := 1.0

@export_group("Parry (perfect block)")
## Press block this soon before a hit lands → parry instead of block.
@export var parry_window := 0.18
## After pressing block, a new parry window can't open for this long (stops button-mashing).
@export var parry_cooldown := 0.4

@export_group("Controls")
## A press is remembered this long, so pressing slightly too early (end of a swing,
## just before landing) still works. Soulslike games call this an input buffer.
@export var input_buffer_time := 0.2

@export_group("Getting hit")
@export var hurt_time := 0.35
@export var knockback_speed := 110.0

## Body holds everything that flips when we turn around (sprite, sword hitbox).
@onready var body: Node2D = $Body
@onready var sprite: AnimatedSprite2D = $Body/Sprite
@onready var hitbox: Hitbox = $Body/Hitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var health: Health = $Health
@onready var stamina: Stamina = $Stamina
@onready var machine: StateMachine = $StateMachine

## Counts down; while above 0 a fresh block press won't open a parry window.
var parry_cooldown_left := 0.0
var _coyote_timer := 0.0
## Seconds left on each remembered press (see input_buffer_time).
var _buffered := {}
const BUFFERED_ACTIONS := ["dodge", "attack_light", "attack_heavy"]
var _jump_buffer_timer := 0.0


func _ready() -> void:
	add_to_group("player")  # enemies find us with get_first_node_in_group("player")
	hurtbox.hurt.connect(_on_hurt)


## Godot calls this 60 times a second. The current state does the work.
func _physics_process(delta: float) -> void:
	parry_cooldown_left = maxf(parry_cooldown_left - delta, 0.0)
	for action in BUFFERED_ACTIONS:
		if Input.is_action_just_pressed(action):
			_buffered[action] = input_buffer_time
		else:
			_buffered[action] = _buffered.get(action, 0.0) - delta
	machine.physics_update(delta)


# ---------- Input buffer (used by states) ----------

## Was this button pressed recently (and not used yet)?
func buffered(action: String) -> bool:
	return _buffered.get(action, 0.0) > 0.0


## Use up a remembered press so it doesn't fire twice.
func consume(action: String) -> void:
	_buffered[action] = 0.0


# ---------- Movement toolbox (used by states) ----------

func facing() -> float:
	return body.scale.x  # 1 = right, -1 = left


func input_direction() -> float:
	return Input.get_axis("move_left", "move_right")  # -1, 0 or +1 (in between on a stick)


## Physics: start speed and gravity worked out from height and time,
## so you only tune the two numbers that matter to a player.
func jump_velocity() -> float:
	return -2.0 * jump_height / jump_time_to_peak


func rise_gravity() -> float:
	return 2.0 * jump_height / (jump_time_to_peak * jump_time_to_peak)


func apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var g := rise_gravity()
	if velocity.y > 0.0:  # in Godot, +y points DOWN, so > 0 means falling
		g *= fall_gravity_multiplier
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)


func handle_jump(delta: float) -> void:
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


func handle_run(direction: float, delta: float) -> void:
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * run_speed, acceleration * delta)
	else:
		apply_friction(delta)


func apply_friction(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func update_facing(direction: float) -> void:
	if direction != 0.0:
		body.scale.x = signf(direction)


## Plays an animation from the start, even if it is already playing.
func play_anim(anim: StringName, speed := 1.0) -> void:
	sprite.speed_scale = speed
	sprite.stop()
	sprite.play(anim)


# ---------- Getting hit ----------

## True if `pos` is in front of us (or exactly level with us).
func is_facing(pos: Vector2) -> bool:
	var side := signf(pos.x - global_position.x)
	return side == 0.0 or side == facing()


## Every hit comes through here. The current state gets the first say:
## Block has an on_hit() that can soften (block) or cancel (parry) the hit.
## If the state doesn't handle it, we take full damage and stagger.
func _on_hurt(hit: Hitbox) -> void:
	if machine.is_in(&"Dead"):
		return
	var state := machine.current
	var handled: bool = state.has_method("on_hit") and state.on_hit(hit)
	if not handled:
		health.take_damage(hit.damage)
	if health.is_dead():
		machine.change_to(&"Dead")
		died.emit()
	elif not handled:
		machine.change_to(&"Hurt", {"from": hit.global_position})
