class_name Enemy
extends CharacterBody2D
## Shared base for every mob. Like the Player, it's a toolbox; the current
## State in $StateMachine decides what to do each frame.
##
## What every enemy gets from here:
##   - health, hit flash, damage numbers, knockback (a short flinch)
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
## For chargers: takes no notice of a knight on a ladder (up there he can't roll or block),
## and treats one-way platforms as ledges, so it never stands on a ladder's top.
@export var spares_climbers := false
## Walking downhill, Godot pulls a walker back onto the ground if it is within this many
## pixels below its feet; otherwise it would hop down a slope in little falls.
@export var slope_snap := 8.0
## The steepest ground (degrees) that still counts as floor. The steep slope tiles are
## exactly 45, so this needs to be a little more.
@export var steepest_floor := 50.0

@export_group("Leap")
## How high it can leap (px); it lands on things up to 8 px lower than that.
## 0 = it never leaps. Needs a "Leap" state (soldiers and skeletons have one).
@export var leap_height := 0.0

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
## How heavy this mob is, in px of shove it shrugs off. A hit pushes it back by
## (the hit's knockback - this). 0 = light mob, takes the full push; a big
## number (bosses) = never moves.
@export var knockback_resistance := 0.0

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
## Chance (0-1) of a sapphire (red or blue, 50/50) from any kill; elites use the
## higher one. Luck adds a little (Balance.luck_sapphire_chance). Each sapphire = +1 potion at a shrine.
@export var sapphire_chance := 0.03
@export var elite_sapphire_chance := 0.25
## How far apart (px) shard drops land from the Ashes, so they don't overlap.
@export var drop_spread := 12.0
## Solid: blocks the player, so you can't walk or roll past it; kill it or jump
## over. Off for flyers (Ghost) and bosses whose charges you're meant to roll through.
@export var solid := true
## How fast (px/s) this enemy slides off the player's head if it lands on it.
@export var slide_off_speed := 150.0

const CLEAR_LOOK := 24.0  # px: wider than two half-bodies, see slide_off_heads()
const SINK_SPEED := 60.0  # px/s: how fast the picture settles onto a slope, see plant_feet()

var _solid_when_clear := false  # waiting for the player to step out before turning solid

const ELITE_TINT := Color(1.5, 1.3, 0.7)  # golden glow
const GRAVITY := 900.0
const FLASH_COLOR := Color(3, 3, 3)
## A knockback push lasts this long (s). The mob's AI pauses meanwhile (a flinch).
const PUSH_TIME := 0.15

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
var _push_left := 0.0  # px of knockback push still to go
var _push_dir := 0.0  # -1 = pushed left, +1 = right
var _push_speed := 0.0  # px/s


func _ready() -> void:
	home_x = global_position.x
	hurtbox.hurt.connect(_on_hurt)
	if elite:
		health.max_health *= elite_health_multiplier
		health.restore_full()
		set_color(ELITE_TINT)
	if starts_dormant:
		machine.initial_state = machine.get_node("Dormant")
	set_solid(solid and not starts_dormant)  # buried ones turn solid when they rise
	if not flying:
		set_collision_mask_value(6, true)  # walkers stand on one-way platforms too
	# Slopes (Godot's own CharacterBody2D settings; the Player sets the same three).
	floor_snap_length = slope_snap
	floor_max_angle = deg_to_rad(steepest_floor)
	floor_constant_speed = true  # same speed uphill and downhill as on the flat


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return  # time is frozen (hit-stop): nothing moves, and _push must not divide by 0
	if CutsceneDirector.is_playing(get_tree()):
		return  # everyone holds still while a scene plays
	if _push_left > 0.0:
		_push(delta)  # flinching: the push replaces the AI for a moment
	else:
		machine.physics_update(delta)
	if _solid_when_clear and not _overlaps_player():
		_solid_when_clear = false
		set_solid(true)
	if not machine.is_in(&"Dead"):
		slide_off_heads(self, func(c): return c is Player, slide_off_speed * delta)
	plant_feet(self, body, delta)


# ---------- Toolbox for states ----------

## Physics layer 3 = enemy bodies, which the player's body bumps into. Solid enemies
## also bump into the player (mask layer 2), so neither walks through the other.
## Turning solid while the player stands inside us (a buried skeleton rising under
## them) would shove them somewhere odd, so then we wait until they step out.
func set_solid(on: bool) -> void:
	_solid_when_clear = on and _overlaps_player()
	if _solid_when_clear:
		return
	set_collision_layer_value(3, on)
	set_collision_mask_value(2, on)


func _overlaps_player() -> bool:
	var shape_node := get_node_or_null("Collision") as CollisionShape2D
	if shape_node == null or not is_inside_tree():
		return false
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape_node.shape
	query.transform = shape_node.global_transform
	query.collision_mask = 2  # the player's body
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## Solid characters must not stand on each other's heads. If `body` is standing on
## something `is_head` says yes to, nudge it `step` px sideways, away from that
## thing's middle, or the other way if a wall is within `CLEAR_LOOK` px. Used by
## Player and Enemy. (Looking a full body width ahead stops it wobbling between the two.)
static func slide_off_heads(body: CharacterBody2D, is_head: Callable, step: float) -> void:
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		var under := hit.get_collider() as Node2D
		if under and hit.get_normal().y < -0.5 and is_head.call(under):
			var away := signf(body.global_position.x - under.global_position.x)
			if away == 0.0:
				away = 1.0
			if body.test_move(body.global_transform, Vector2(away * CLEAR_LOOK, 0)):
				away = -away  # a wall that way
			body.move_and_collide(Vector2(away * step, 0))
			return


## Our collision shape is a box, and a box rests on a slope by one bottom corner, so
## its middle hangs a few pixels in the air. This draws the character (`pivot`, its
## "Body" node) that much lower, so the feet look planted. Only the picture moves: on
## flat ground and in the air the amount is 0. Used by Player and Enemy.
static func plant_feet(body: CharacterBody2D, pivot: Node2D, delta: float) -> void:
	var sink := 0.0
	var shape_node := body.get_node_or_null("Collision") as CollisionShape2D
	if body.is_on_floor() and shape_node and shape_node.shape is RectangleShape2D:
		var normal := body.get_floor_normal()  # points straight out of the ground
		sink = shape_node.shape.size.x / 2.0 * absf(normal.x / normal.y)
	pivot.position.y = move_toward(pivot.position.y, sink, SINK_SPEED * delta)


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
	return player_alive() and not spares(p) \
		and distance_to_player() <= detect_range \
		and absf(p.global_position.y - global_position.y) <= detect_height


## Is this a knight on a ladder, and are we the kind that leaves him alone there?
func spares(p: Player) -> bool:
	return spares_climbers and p.machine.is_in(&"Climb")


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
	if ledge_ahead(signf(velocity.x)):
		velocity.x = 0.0
		return true
	return false


## Is there a drop deeper than `max_step_down` just ahead of its feet, going `direction` (-1 / +1)?
func ledge_ahead(direction: float) -> bool:
	var from := global_position + Vector2(direction * ledge_look_ahead, -4.0)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 4.0 + max_step_down), 1 if spares_climbers else 1 | 32)  # world (+ platforms)
	ray.hit_from_inside = true  # walking uphill, the look-ahead point is inside the slope: that is ground too
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## True while it stands behind its guard instead of coming closer (see the Deserter).
func holds_back() -> bool:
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
	knock_back(signf(global_position.x - hit.global_position.x), hit.knockback)
	if critical:
		machine.change_to(engage_state)  # the riposte ends the stun
	elif machine.is_in(&"Patrol"):
		machine.change_to(engage_state)  # hit from afar: now it's angry


## Shove us `distance` px (minus our resistance) away in `direction` (-1 / +1).
func knock_back(direction: float, distance: float) -> void:
	var shove := distance - knockback_resistance
	if shove <= 0.0 or direction == 0.0:
		return  # too heavy to move
	if not flying and not is_on_floor():
		return  # mid-leap: let the jump play out
	_push_dir = signf(direction)
	_push_speed = shove / PUSH_TIME
	_push_left = shove
	velocity.x = 0.0  # don't carry the old run on afterwards


func is_flinching() -> bool:
	return _push_left > 0.0


## One frame of knockback. Walls stop it; walkers are never pushed off a ledge.
func _push(delta: float) -> void:
	var step := minf(_push_speed * delta, _push_left)  # never overshoot the shove
	_push_left -= step
	velocity.x = _push_dir * step / delta
	if keep_off_ledges():
		_push_left = 0.0
	apply_gravity(delta)
	move_and_slide()
	velocity.x = 0.0
	if is_on_wall():
		_push_left = 0.0  # pinned against a wall: the flinch ends


## Out of health (a killing blow, or falling into a pit): rewards, save, `died`.
func die() -> void:
	if machine.is_in(&"Dead"):
		return
	health.take_damage(health.current)
	_push_left = 0.0  # stop any flinch so the Dead state runs at once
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
	if roll((elite_sapphire_chance if elite else sapphire_chance) + GameState.sapphire_chance_bonus()):
		drop(Pickup.Kind.RED_SAPPHIRE if roll(0.5) else Pickup.Kind.BLUE_SAPPHIRE, 1, drop_spread * 2.0)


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
