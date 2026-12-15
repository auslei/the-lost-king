class_name Enemy
extends CharacterBody2D
## Shared base for every mob. Like the Player, it's a toolbox; the current
## State in $StateMachine decides what to do each frame.
##
## What every enemy gets from here:
##   - health, hit flash, damage numbers, small knockback
##   - stunned by a parry (state "Stagger") → next hit is a critical
##   - death puff and removal (state "Dead"), `died` signal
##   - rewards on death: Ashes for everyone; elites may also drop shards (as pickups)
##   - helpers: find the player, face them, distance checks, gravity
##
## A new mob = new scene using this script + its own behaviour states.

signal died

## The state it returns to after a stun or a riposte ("Chase" for walkers, "Hover" for ghosts).
@export var engage_state: StringName = &"Chase"
## Start buried; rise out of the ground when the player comes near (needs a "Dormant" state).
@export var starts_dormant := false

@export_group("Senses")
## Notices the player within this many pixels (and roughly the same height).
@export var detect_range := 140.0
## Gives up the chase beyond this distance.
@export var lose_range := 260.0
## Max height difference to notice the player.
@export var detect_height := 64.0

@export_group("Movement")
@export var patrol_speed := 30.0
@export var chase_speed := 70.0
## Walks back and forth this far either side of where it was placed.
@export var patrol_distance := 60.0
## Ghosts and other floaters ignore gravity.
@export var flying := false
## How far ahead of its feet (pixels) a walker looks for floor, so it stops at
## ledges instead of walking into a pit.
@export var ledge_look_ahead := 12.0
## The biggest drop (pixels) a walker will step down to follow you. Anything
## deeper — or a pit with no floor at all — counts as a ledge and it stops.
@export var max_step_down := 72.0

@export_group("Melee attack")
## Starts a swing when the player is this close.
@export var attack_range := 34.0
@export var attack_damage := 18.0
## The red wind-up before the swing — your cue to roll, block or parry.
@export var telegraph_time := 0.55
@export var strike_time := 0.18
## Forward lunge during the strike.
@export var lunge_speed := 120.0
## Vulnerable pause after the swing — your cue to punish.
@export var recover_time := 0.6

@export_group("Getting hit")
## Pitch of the hurt sound (1 = normal; higher = squeakier than the knight's grunt).
@export var hurt_sound_pitch := 1.25
@export var stagger_time := 1.5
@export var critical_multiplier := 3.0
@export var knockback_speed := 40.0

@export_group("Rewards")
## Ashes given when killed (Luck adds a bit more).
@export var ashes_reward := 30
## Elite: a tougher, glowing version (×2 health, ×2 Ashes) that may drop shards.
@export var elite := false
@export var elite_health_multiplier := 2.0
@export var elite_ashes_multiplier := 2.0
## Elite only: chance (0-1) of dropping a shard, and of a rare shard. Luck adds to both.
@export var shard_chance := 0.5
@export var rare_shard_chance := 0.1
## How far apart (px) shard drops land from the Ashes, so they don't overlap.
@export var drop_spread := 12.0

const ELITE_TINT := Color(1.5, 1.3, 0.7)  # golden glow
const GRAVITY := 900.0
const FLASH_COLOR := Color(3, 3, 3)

@onready var body: Node2D = $Body
@onready var sprite: AnimatedSprite2D = $Body/Sprite
@onready var hitbox: Hitbox = get_node_or_null("Body/Hitbox")  # ghosts have none (they shoot)
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var health: Health = $Health
@onready var machine: StateMachine = $StateMachine

## Where it was placed; patrols around this point.
var home_x: float
## The colour the sprite returns to after a hit flash. States change it (red wind-up, purple stun).
var base_color := Color.WHITE
var _flash_tween: Tween


func _ready() -> void:
	home_x = global_position.x
	hurtbox.hurt.connect(_on_hurt)
	if elite:
		health.max_health *= elite_health_multiplier
		health.restore_full()
		set_color(ELITE_TINT)
	if starts_dormant:
		machine.initial_state = machine.get_node("Dormant")


func _physics_process(delta: float) -> void:
	if CutsceneDirector.is_playing(get_tree()):
		return  # everyone holds still while a scene plays
	machine.physics_update(delta)


# ---------- Toolbox for states ----------

func player() -> Node2D:
	return get_tree().get_first_node_in_group("player")


func player_alive() -> bool:
	var p := player()
	return p != null and not p.health.is_dead()


func distance_to_player() -> float:
	var p := player()
	return INF if p == null else absf(p.global_position.x - global_position.x)


func can_see_player() -> bool:
	var p := player()
	return player_alive() \
		and distance_to_player() <= detect_range \
		and absf(p.global_position.y - global_position.y) <= detect_height


func face(direction: float) -> void:
	if direction != 0.0:
		body.scale.x = signf(direction)


func facing() -> float:
	return body.scale.x


func face_player() -> void:
	var p := player()
	if p:
		face(p.global_position.x - global_position.x)


## Call before move_and_slide(): if we're about to walk off a ledge, stop.
## Returns true if it stopped us (Patrol uses that to turn around).
func keep_off_ledges() -> bool:
	if flying or not is_on_floor() or velocity.x == 0.0:
		return false
	var from := global_position + Vector2(signf(velocity.x) * ledge_look_ahead, -4.0)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 4.0 + max_step_down), 1)  # 1 = world layer
	if get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		velocity.x = 0.0
		return true
	return false


func apply_gravity(delta: float) -> void:
	if not flying and not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 400.0)


## The resting colour: golden for elites, plain otherwise. States return to this.
func normal_color() -> Color:
	return ELITE_TINT if elite else Color.WHITE


func set_color(color: Color) -> void:
	base_color = color
	if not (_flash_tween and _flash_tween.is_running()):
		sprite.modulate = color


# ---------- Being hit / parried ----------

## Called when the player's parry (perfect block) catches our attack.
func on_parried() -> void:
	if not machine.is_in(&"Dead"):
		machine.change_to(&"Stagger")


func _on_hurt(hit: Hitbox) -> void:
	if machine.is_in(&"Dead"):
		return
	var damage := hit.damage
	var critical := machine.is_in(&"Stagger")
	if critical:
		damage *= critical_multiplier
	var state_before := machine.current
	var dealt := health.take_damage(damage)
	_flash()
	if critical:
		PopupText.spawn(self, "CRITICAL %d" % roundi(dealt), Color(1, 0.5, 0.2), Vector2(-24, -60))
	else:
		PopupText.spawn(self, str(roundi(dealt)))
	if health.is_dead():
		die()  # plays the death sound (no grunt on top)
		return
	Sfx.play(self, Sfx.HURT, hurt_sound_pitch)
	if machine.current != state_before:
		return  # the hit itself changed our state (a boss entering phase 2): leave it
	velocity.x = signf(global_position.x - hit.global_position.x) * knockback_speed
	if critical:
		machine.change_to(engage_state)  # the riposte ends the stun
	elif machine.is_in(&"Patrol"):
		machine.change_to(engage_state)  # hit from afar: now it's angry


## Out of health (a killing blow, or falling into a pit): rewards, save, `died`.
func die() -> void:
	if machine.is_in(&"Dead"):
		return
	health.take_damage(health.current)
	machine.change_to(&"Dead")
	Sfx.play(self, Sfx.KILL)
	_give_rewards()
	GameState.save()  # the kill is saved; its drops are saved once picked up
	died.emit()


## Rewards fall on the ground as pickups (see Pickup); walk into them to collect.
func _give_rewards() -> void:
	var ashes := roundi(ashes_reward * (elite_ashes_multiplier if elite else 1.0) * GameState.ashes_multiplier())
	drop(Pickup.Kind.ASHES, ashes)
	if elite:
		_drop_shards()


func _drop_shards() -> void:
	var bonus := GameState.shard_chance_bonus()
	if roll(shard_chance + bonus):
		drop(Pickup.Kind.SHARD, 1, -drop_spread)
	if roll(rare_shard_chance + bonus):
		drop(Pickup.Kind.RARE_SHARD, 1, drop_spread)


## Drops a pickup where we died, `spread` px to the side so drops don't overlap.
func drop(kind: Pickup.Kind, amount: int, spread := 0.0) -> void:
	Pickup.spawn(get_parent(), global_position, kind, amount, spread)


## True with the given chance (0.3 = 30% of the time).
func roll(chance: float) -> bool:
	return randf() < chance


func _flash() -> void:
	if _flash_tween:
		_flash_tween.kill()
	sprite.modulate = FLASH_COLOR
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", base_color, 0.12)
