extends State
## Weapon skill (O / F / pad Y). Move has already paid the Focus before we get here.
## What happens depends on the weapon in hand (its `skill` field):
##   charge — lance: invincible dash forward, hitting everything on the way.
##   slam   — greatsword: slow wind-up, then one blow that hits BOTH sides at once.
##   flurry — daggers: several quick stabs in a row.
## Skills run on timers (not animation frames) because the lance frames are only
## stand-ins: we freeze the sprite on a pose that looks right.

const SLAM_COLOR := Color(1.0, 0.6, 0.3)
const SLAM_SPARKS_AT := 50.0  # where the dust sparks appear, either side (looks only)
const GHOST_EVERY := 0.05     # seconds between charge ghost images

var _skill := ""
var _time := 0.0
var _hits := 0  # flurry stabs done / whether the slam has landed (0 or 1)
var _ghost_timer := 0.0


func enter(_msg := {}) -> void:
	var p: Player = actor
	_skill = p.weapon().skill
	_time = 0.0
	_hits = 0
	_ghost_timer = 0.0
	p.sprite.modulate = p.weapon().tint
	Sfx.play(p, Sfx.ATTACK, p.skill_swing_pitch)
	match _skill:
		"charge":
			p.hurtbox.invincible = true
			_pose(p, &"attack_light", 1)  # thrust pose: arm out
			p.hitbox.activate(p.skill_damage)
		"slam":
			_pose(p, &"attack_heavy", 3)  # wind-up: arms high
		"flurry":
			_stab(p)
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
		"flurry": _flurry(p, delta)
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


func _flurry(p: Player, delta: float) -> void:
	p.apply_friction(delta)
	if _time >= _hits * p.flurry_interval:
		if _hits < p.flurry_hits:
			_stab(p)
		elif _time >= p.flurry_hits * p.flurry_interval:
			machine.change_to(&"Move")  # one beat of recovery after the last stab


## One flurry stab. Switching the hitbox on again lets it hit the same enemy again.
func _stab(p: Player) -> void:
	_hits += 1
	_pose(p, &"attack_light", 1 + _hits % 2)  # flick between arm out and pulling back
	p.hitbox.activate(p.skill_damage)
	p.velocity.x = p.facing() * p.flurry_step_speed  # small step forward each stab


## Freeze an attack animation on one frame.
func _pose(p: Player, anim: StringName, frame: int) -> void:
	p.sprite.play(anim)
	p.sprite.pause()
	p.sprite.frame = frame
