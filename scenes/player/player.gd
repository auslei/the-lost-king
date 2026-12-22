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
## Tried to drink with none of the selected potion left, or with that bar full (the HUD flashes it).
signal potion_refused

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

@export_group("Attack zone")
## The heavy attack is an overhead chop: its zone runs from this high above
## your feet (px) all the way down to the ground.
@export var heavy_zone_top := 56.0
## The heavy chop reaches this many times further than the weapon's normal reach.
@export var heavy_reach_bonus := 1.25
## How far (px) a light hit shoves a mob back. Heavy mobs shrug some of it off.
@export var light_knockback := 12.0
## How far (px) a heavy chop shoves a mob back.
@export var heavy_knockback := 30.0

@export_group("Combo")
## A heavy attack started during a light swing, or this soon (s) after one ends, is a combo.
@export var combo_window := 0.4
## A combo heavy deals this many times its normal damage.
@export var combo_multiplier := 2.0

@export_group("Hit feel")
## The game freezes this long (s) when a light hit lands. 0 = no freeze.
@export var hit_stop_light := 0.05
## Freeze for a heavy hit: longer, so it feels heavier.
@export var hit_stop_heavy := 0.1
## Freeze for a weapon skill hit.
@export var hit_stop_skill := 0.08
## Heavy and skill hits shake the camera this many pixels... (0 = no shake)
@export var hit_shake := 2.0
## ...for this long (s).
@export var hit_shake_time := 0.15

@export_group("Focus")
## Focus gained each time a light or heavy attack lands.
@export var focus_per_hit := 8.0
## Focus gained by a parry. Rewards the riskiest move.
@export var focus_per_parry := 35.0

@export_group("Weapon skills")
## Charge (lance): a fast invincible dash, hitting everything on the way.
@export var charge_speed := 320.0
@export var charge_time := 0.3
## Slam (greatsword): wind-up, then a blow that hits both sides at once.
@export var slam_windup := 0.4
## How long the slam's hit zone stays switched on.
@export var slam_active_time := 0.1
@export var slam_recover := 0.35
## Throw (daggers): a knife flies straight ahead at this speed (px/s).
@export var knife_speed := 320.0
## The knife vanishes after flying this far (px): about half a screen.
@export var knife_range := 240.0
## How high above your feet the knife flies (px). Low enough to hit a hound.
@export var knife_height := 16.0
## How long the knight stays in the throwing pose (s).
@export var throw_recover := 0.25

@export_group("Potions")
## How long a drink takes (s). You walk slowly; get hit before the end and it's wasted.
@export var drink_time := 0.6
@export var drink_walk_speed := 40.0
## Share of max health a health potion gives back (0.5 = half).
@export var health_potion_heal := 0.5
## Share of max Focus a mana potion gives back.
@export var mana_potion_focus := 0.5

@export_group("Enemies")
## How fast you slide off an enemy's head (px/s). Enemies are solid: no standing on them.
@export var enemy_slide_off_speed := 150.0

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

@export_group("Sounds")
## Pitch of the swing sound for heavy attacks (below 1 = deeper whoosh).
@export var heavy_swing_pitch := 0.8
## Pitch of the swing sound for weapon skills.
@export var skill_swing_pitch := 0.7

@export_group("Ladders and platforms")
## Climbing speed on a ladder (px/s).
@export var climb_speed := 70.0
## Jumping off a ladder gives this share of a full jump (a small hop).
@export var ladder_hop := 0.45
## After jumping off a ladder, it can't be grabbed again for this long (s),
## so holding Up doesn't snap you straight back on.
@export var ladder_regrab_time := 0.3
## Dropping through a platform: it stays solid again once your feet are this far
## (px) below where you stood. A bit more than a platform's collision is thick.
@export var drop_depth := 10.0
## Safety net (s): platforms become solid again after this, even mid-drop.
@export var drop_max_time := 0.5

@export_group("Slopes")
## Walking downhill, the ground drops away under our feet every frame. Godot pulls us
## back down onto it if it is within this many pixels; otherwise we'd hop down in little
## falls. Must be more than the fastest move (a roll) drops in one frame on the steepest slope.
@export var slope_snap := 8.0
## The steepest ground (degrees) that still counts as floor. The steep slope tiles are
## exactly 45, so this needs to be a little more. Anything steeper is a wall.
@export var steepest_floor := 50.0

@export_group("Getting hit")
@export var hurt_time := 0.35
@export var knockback_speed := 110.0

## Body holds everything that flips when we turn around (sprite, sword hitbox).
@onready var body: Node2D = $Body
@onready var sprite: AnimatedSprite2D = $Body/Sprite
@onready var hitbox: Hitbox = $Body/Hitbox
## The weapon in hand, drawn as its own sprite on top of the knight (see HAND).
@onready var weapon_sprite: Sprite2D = $Body/Weapon
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var health: Health = $Health
@onready var stamina: Stamina = $Stamina
@onready var machine: StateMachine = $StateMachine
@onready var arsenal: Arsenal = $Arsenal
@onready var focus: Focus = $Focus
## Wide hit zone around the knight, used by the Slam skill. Not inside Body, so it doesn't flip.
@onready var skill_hitbox: Hitbox = $SkillHitbox
@onready var camera: Camera2D = $Camera

## Attack numbers come from the weapon in hand, with its upgrades applied,
## then your attributes (Strength for attacks, Intelligence for skills).
## These are read-only "properties": they look like variables, but each one
## runs a tiny function every time it's read, so they always match the weapon.
var light_damage: float:
	get: return arsenal.scaled(weapon().light_damage) * GameState.attack_multiplier()
var heavy_damage: float:
	get: return arsenal.scaled(weapon().heavy_damage) * GameState.attack_multiplier()
var skill_damage: float:
	get: return arsenal.scaled(weapon().skill_damage) * GameState.skill_multiplier()
var light_stamina: float:
	get: return weapon().light_stamina
var heavy_stamina: float:
	get: return weapon().heavy_stamina

## Counts down; while above 0 a fresh block press won't open a parry window.
var parry_cooldown_left := 0.0
## Counts down after a light swing ends; a heavy started while above 0 is a combo.
var combo_time_left := 0.0
## Seconds of camera shake left (see hit_shake).
var _shake_left := 0.0
var _coyote_timer := 0.0
## Seconds left on each remembered press (see input_buffer_time).
var _buffered := {}
const BUFFERED_ACTIONS := ["dodge", "attack_light", "attack_heavy", "weapon_skill", "switch_weapon", "drink", "swap_potion"]
var _jump_buffer_timer := 0.0
## Physics layer 6 = one-way platforms (see scenes/world/platform.gd).
const PLATFORM_LAYER := 6
## While dropping through a platform: seconds left, and how low the feet must get
## before platforms collide again.
var _drop_time_left := 0.0
var _drop_below_y := 0.0
## Counts down after letting go of a ladder (see ladder_regrab_time).
var ladder_cooldown := 0.0
var _base_health: float
var _base_stamina: float
var _base_focus: float


func _ready() -> void:
	add_to_group("player")  # enemies find us with get_first_node_in_group("player")
	# Slopes (these three are Godot's own CharacterBody2D settings; see the "Slopes" exports).
	floor_snap_length = slope_snap
	floor_max_angle = deg_to_rad(steepest_floor)
	floor_constant_speed = true  # same speed uphill and downhill as on the flat
	hurtbox.hurt.connect(_on_hurt)
	hitbox.landed.connect(_on_hit_landed)
	skill_hitbox.landed.connect(_on_hit_landed)
	sprite.frame_changed.connect(_place_weapon)
	sprite.animation_changed.connect(_place_weapon)
	# Each player gets its own copy of the hitbox shape, so changing its size
	# for a weapon's reach doesn't change every other copy of the scene.
	hitbox_shape().shape = hitbox_shape().shape.duplicate()
	arsenal.changed.connect(_equip)
	_equip()
	# Remember the scene's own maximums; attributes add on top of them.
	_base_health = health.max_health
	_base_stamina = stamina.max_stamina
	_base_focus = focus.max_focus
	apply_attributes()


## Sets max health/stamina/Focus from Endurance and Intelligence, and fills
## health and stamina. Called on spawn and after a level-up at a shrine.
func apply_attributes() -> void:
	health.max_health = _base_health + GameState.bonus_health()
	health.restore_full()
	stamina.max_stamina = _base_stamina + GameState.bonus_stamina()
	stamina.current = stamina.max_stamina
	stamina.changed.emit(stamina.current, stamina.max_stamina)
	focus.max_focus = _base_focus + GameState.bonus_focus()
	focus.gain(0.0)  # clamps and tells the HUD


## Camera shake: jiggle the camera's offset a little less every frame until it's over.
func _process(delta: float) -> void:
	if _shake_left <= 0.0:
		return
	_shake_left -= delta
	var strength := hit_shake * maxf(_shake_left, 0.0) / hit_shake_time
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength


## Godot calls this 60 times a second. The current state does the work.
func _physics_process(delta: float) -> void:
	parry_cooldown_left = maxf(parry_cooldown_left - delta, 0.0)
	ladder_cooldown = maxf(ladder_cooldown - delta, 0.0)
	combo_time_left = maxf(combo_time_left - delta, 0.0)
	if not (machine.is_in(&"Move") or machine.is_in(&"Attack")):
		combo_time_left = 0.0  # a roll, block, skill or getting hit breaks the combo
	_update_drop(delta)
	for action in BUFFERED_ACTIONS:
		if Input.is_action_just_pressed(action):
			_buffered[action] = input_buffer_time
		else:
			_buffered[action] = _buffered.get(action, 0.0) - delta
	machine.physics_update(delta)
	# Enemies are solid, so you could land on one's head and stand out of its reach: slide off.
	if not machine.is_in(&"Dead") and not machine.is_in(&"Scripted"):
		Enemy.slide_off_heads(self, func(c): return c is Enemy, enemy_slide_off_speed * delta)
	Enemy.plant_feet(self, body, delta)


# ---------- Potions ----------

## False when that bar is already full (drinking would waste the potion).
func potion_needed(kind: String) -> bool:
	if kind == "health":
		return health.current < health.max_health
	return focus.current < focus.max_focus


## The potion did its work (end of the Drink state).
func apply_potion(kind: String) -> void:
	if kind == "health":
		health.heal(health.max_health * health_potion_heal)
	else:
		focus.gain(focus.max_focus * mana_potion_focus)


# ---------- Input buffer (used by states) ----------

## Was this button pressed recently (and not used yet)?
func buffered(action: String) -> bool:
	return _buffered.get(action, 0.0) > 0.0


## Use up a remembered press so it doesn't fire twice.
func consume(action: String) -> void:
	_buffered[action] = 0.0


# ---------- Weapons ----------

func weapon() -> Weapon:
	return arsenal.current()


func hitbox_shape() -> CollisionShape2D:
	return $Body/Hitbox/Shape


## The weapon's hit zone starts at the knight's front (10 px) and ends at its reach.
const WEAPON_START := 10.0


func _equip() -> void:
	set_swing_zone(false)
	weapon_sprite.texture = weapon().sprite
	weapon_sprite.offset = -weapon().grip  # the grip sits on the fist

## Where the knight's fist is on each frame that shows the weapon, and the weapon's angle.
## Fist = pixel in the 100 x 80 animation cell (read off the full-size Nano Banana sheets and
## converted with the scale/offset tools/nb_strips.gd prints); angle in
## degrees: 0 = pointing forward, -90 = straight up, +45 = down into the ground in front.
## Animations not listed here (idle, run, roll...) hide the weapon.
const HAND := {
	# Thrust: the weapon is drawn back level at the chest (frame 0), shoots forward with the
	# arm straight out (frame 1, a slight downward angle), then comes back level (frame 2).
	&"attack_light": [[Vector2(50, 28), 2.0], [Vector2(68, 23), 8.0], [Vector2(46, 29), 2.0]],
	# Overhead slam: both fists rise above the helm (frames 1-3), then crash down (4-6).
	&"attack_heavy": [
		[Vector2(67, 28), -60.0], [Vector2(67, 15), -100.0], [Vector2(55, 6), -110.0],
		[Vector2(50, 3), -120.0], [Vector2(75, 26), 35.0], [Vector2(66, 38), 45.0],
		[Vector2(67, 36), 45.0], [Vector2(64, 27), 30.0]],
	# Block and parry guard with a shield (drawn into the art, front arm); the weapon is held
	# low in the back hand, trailing behind him (150 = pointing back and a little down).
	&"block": [[Vector2(45, 36), 150.0], [Vector2(45, 35), 150.0]],
	&"parry": [[Vector2(45, 37), 150.0], [Vector2(45, 36), 150.0], [Vector2(44, 34), 150.0], [Vector2(43, 37), 150.0]],
	# Guarded walk: same as block, the weapon trailing low behind.
	&"block_walk": [[Vector2(45, 35), 150.0], [Vector2(44, 34), 150.0], [Vector2(44, 34), 150.0], [Vector2(44, 35), 150.0]],
	# Swing (greatsword, scythe): drawn back at the hip pointing up behind him, swept
	# through to straight ahead (frame 2 = the hit), then carried up over the shoulder.
	&"attack_light_swing": [[Vector2(49, 33), -140.0], [Vector2(64, 32), -60.0], [Vector2(67, 25), 5.0], [Vector2(62, 21), -75.0]],
	# Quick cut (daggers): held ready, snapped straight out (frame 1 = the hit), dropped low, back.
	&"attack_light_quick": [[Vector2(65, 34), 20.0], [Vector2(70, 23), 0.0], [Vector2(66, 34), 30.0], [Vector2(62, 34), 20.0]],
	# Leaping stab (daggers): coiled, launched, both arms out (frame 2 = the hit), recover.
	&"attack_heavy_quick": [[Vector2(66, 32), 20.0], [Vector2(69, 28), 0.0], [Vector2(72, 21), 0.0], [Vector2(63, 32), 20.0]],
}


## Puts the weapon in the knight's fist for the current frame (or hides it).
func _place_weapon() -> void:
	var poses: Array = HAND.get(sprite.animation, [])
	weapon_sprite.visible = sprite.frame < poses.size()
	if weapon_sprite.visible:
		var pose: Array = poses[sprite.frame]
		weapon_sprite.position = sprite.position + sprite.offset + pose[0]
		weapon_sprite.rotation_degrees = pose[1]


## Shape the sword's hit zone for a light swing or a heavy chop.
## Remember: +y points DOWN in Godot, and y = 0 is at our feet.
func set_swing_zone(heavy: bool) -> void:
	var shape := hitbox_shape()
	var reach := weapon().reach * (heavy_reach_bonus if heavy else 1.0)
	var length := maxf(reach - WEAPON_START, 1.0)  # reach must be past the body
	var height := heavy_zone_top if heavy else weapon().light_zone_height
	shape.shape.size = Vector2(length, height)
	shape.position.x = WEAPON_START + length / 2.0
	# Heavy: bottom edge on the ground. Light: bottom edge 4 px above it (a 32 px zone
	# is centred on the body, 20 px up; a taller one only grows upwards).
	shape.position.y = -height / 2.0 if heavy else -4.0 - height / 2.0


## Our light/heavy attack connected: earn some Focus. (Skills don't earn Focus,
## or one skill could pay for the next.)
func _on_hit_landed(target: Hurtbox) -> void:
	# Walls give no Focus, and neither does a hit that a shield stopped (the Deserter's `guards`).
	var stopped: bool = target.owner.has_method(&"guards") and target.owner.guards(hitbox)
	if machine.is_in(&"Attack") and not target.owner is BreakableWall and not stopped:
		focus.gain(focus_per_hit)
	if machine.is_in(&"Attack"):
		var heavy: bool = machine.current.is_heavy()
		hit_feel(hit_stop_heavy if heavy else hit_stop_light, heavy)
	else:
		hit_feel(hit_stop_skill, true)


## A thrown knife landed (skill.gd connects the knife's hitbox to this).
func on_knife_landed(_target: Hurtbox) -> void:
	if not health.is_dead():  # no freeze in the middle of your own death
		hit_feel(hit_stop_skill, true)


## Hit-stop (the game freezes for `stop` seconds) and, if `shake`, a short camera shake.
func hit_feel(stop: float, shake: bool) -> void:
	if shake and hit_shake > 0.0 and hit_shake_time > 0.0:
		_shake_left = hit_shake_time
	HitStop.freeze(get_tree(), stop)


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

	# Down + Jump while standing on a one-way platform: drop through it instead.
	# (On normal ground Down + Jump is just a jump.)
	if _jump_buffer_timer > 0.0 and Input.is_action_pressed("move_down") and standing_on_platform():
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		drop_through()
		return

	var can_jump := is_on_floor() or _coyote_timer > 0.0
	if _jump_buffer_timer > 0.0 and can_jump:
		velocity.y = jump_velocity()
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		Sfx.play(self, Sfx.JUMP)

	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


## True when everything we stand on is a one-way platform (not half on solid ground).
func standing_on_platform() -> bool:
	if not is_on_floor():
		return false
	var found := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y < -0.5:  # something under our feet
			if not c.get_collider() is OneWayPlatform:
				return false
			found = true
	return found


## Stop colliding with platforms until our feet are below the one we stood on.
func drop_through() -> void:
	set_collision_mask_value(PLATFORM_LAYER, false)
	_drop_below_y = global_position.y + drop_depth
	_drop_time_left = drop_max_time


func _update_drop(delta: float) -> void:
	if _drop_time_left <= 0.0:
		return
	_drop_time_left -= delta
	if global_position.y > _drop_below_y or _drop_time_left <= 0.0:
		_drop_time_left = 0.0
		if not machine.is_in(&"Climb"):  # climbing manages platforms itself
			set_collision_mask_value(PLATFORM_LAYER, true)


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
		Sfx.play(self, Sfx.HURT)
	if health.is_dead():
		die()
	elif not handled:
		machine.change_to(&"Hurt", {"from": hit.global_position})


## Lose all health at once and go to the Dead state (a fatal hit, or falling into a pit).
func die() -> void:
	if machine.is_in(&"Dead"):
		return
	health.take_damage(health.current)
	machine.change_to(&"Dead")
	died.emit()
