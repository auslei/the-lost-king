extends State
## Weapon skill (O / F / pad Y). Move has already paid the Focus before we get here.
## What happens depends on the weapon in hand (its `skill` field):
##   charge — lance: invincible dash forward, hitting everything on the way.
##   slam   — greatsword: slow wind-up, then one blow that hits BOTH sides at once.
##   throw  — daggers: throws a knife that flies straight until it hits a mob or a wall.
## Skills run on timers (not animation frames) because the lance frames are only
## stand-ins: we freeze the sprite on a pose that looks right.

const SLAM_COLOR := Color(1.0, 0.6, 0.3)
const SLAM_SPARKS_AT := 50.0  # where the dust sparks appear, either side (looks only)
const GHOST_EVERY := 0.05     # seconds between charge ghost images

var _skill := ""
var _time := 0.0
var _hits := 0  # whether the slam has landed (0 or 1)

const KNIFE := preload("res://scenes/player/knife.tscn")
## How far in front of the knight the knife appears (px). Its height is Player.knife_height.
const KNIFE_AHEAD := 14.0
var _ghost_timer := 0.0


func enter(_msg := {}) -> void:
	var p: Player = actor
	_skill = p.weapon().skill
	_time = 0.0
	_hits = 0
	_ghost_timer = 0.0
	p.sprite.modulate = p.weapon().tint
	Sfx.play(p, Sfx.swing_for(p.weapon().type), p.skill_swing_pitch)
	match _skill:
		"charge":
			p.hurtbox.invincible = true
			_pose(p, &"attack_light", 1)  # thrust pose: arm out
			p.hitbox.activate(p.skill_damage)
		"slam":
			_pose(p, &"attack_heavy", 3)  # wind-up: arms high
		"throw":
			_pose(p, &"attack_light", 1)  # arm out: the knife has just left the hand
			var knife: Node2D = KNIFE.instantiate()
			knife.color = p.weapon().tint
			knife.max_range = p.knife_range
			knife.setup(Vector2.ZERO, Vector2(p.facing() * p.knife_speed, 0.0), p.skill_damage)
			p.get_parent().add_child(knife)
			knife.hitbox.landed.connect(p.on_knife_landed)  # hit-stop and shake when it lands
			knife.global_position = p.global_position + Vector2(p.facing() * KNIFE_AHEAD, -p.knife_height)
		_:
			push_error("Unknown skill '%s' on %s" % [_skill, p.weapon().display_name])


func exit() -> void:
	var p: Player = actor
	p.hitbox.deactivate()
	p.skill_hitbox.deactivate()
	p.hurtbox.invincible = false
	p.sprite.modulate = Color.WHITE


func physics_update(delta: float) -> void:
	var p: Player = actor
	_time += delta
	match _skill:
		"charge": _charge(p)
		"slam": _slam(p, delta)
		"throw": _throw(p, delta)
		_: machine.change_to(&"Move")  # unknown skill name in the weapon file: don't get stuck
	p.apply_gravity(delta)
	p.move_and_slide()


func _charge(p: Player) -> void:
	p.velocity.x = p.facing() * p.charge_speed
	_ghost_timer -= get_physics_process_delta_time()
	if _ghost_timer <= 0.0:
		_ghost_timer = GHOST_EVERY
		Afterimage.spawn_from(p.sprite, Color(1.0, 0.9, 0.6, 0.5))
	if _time >= p.charge_time:
		p.velocity.x = 0.0
		machine.change_to(&"Move")


func _slam(p: Player, delta: float) -> void:
	p.apply_friction(delta)
	if _hits == 0 and _time >= p.slam_windup:
		_hits = 1
		_pose(p, &"attack_heavy", 5)  # the blow: chopped down
		p.skill_hitbox.activate(p.skill_damage)
		for side in [-1.0, 1.0]:
			Spark.spawn(p, Vector2(side * SLAM_SPARKS_AT, -4), SLAM_COLOR, 14.0)
	if _time >= p.slam_windup + p.slam_active_time:
		p.skill_hitbox.deactivate()
	if _time >= p.slam_windup + p.slam_recover:
		machine.change_to(&"Move")


func _throw(p: Player, delta: float) -> void:
	p.apply_friction(delta)
	if _time >= p.throw_recover:
		machine.change_to(&"Move")


## Freeze an attack animation on one frame.
func _pose(p: Player, anim: StringName, frame: int) -> void:
	p.sprite.play(anim)
	p.sprite.pause()
	p.sprite.frame = frame
