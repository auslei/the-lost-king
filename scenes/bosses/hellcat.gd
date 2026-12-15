class_name Hellcat
extends Boss
## The Hellcat: a fast, animal boss.
##   Phase 1: Pounce (leaps at you) and Swipe (2-hit claw combo).
##   Phase 2: faster, and adds Charge — a dash across the room that leaves fire.
## Every timing is divided by tempo(), so phase 2 is quicker everywhere.
## The pack only has its run cycle; attacks use frozen run frames as stand-in poses.

@export_group("Hellcat moves")
## Pause between moves (seconds, before tempo).
@export var move_cooldown := 0.7
## Pounce when the player is farther than this; swipe when within attack_range.
@export var pounce_min_range := 70.0
@export var pounce_damage := 30.0
## Height of the pounce leap (upward speed).
@export var pounce_jump_speed := 280.0
## Phase 2: chance to charge instead of pouncing when far away.
@export var charge_chance := 0.5
@export var charge_speed := 330.0
@export var charge_damage := 28.0
## How far the charge goes at most (it also stops at a wall).
@export var charge_distance := 420.0
@export var fire_damage := 8.0
## A fire patch every this many pixels of the charge, burning this many seconds.
@export var fire_spacing := 28.0
@export var fire_life := 3.0
## Fire burns whoever stands in it once every this many seconds.
@export var fire_tick := 0.5
## Swipe: how long each claw hit is live, and the pause between the two hits (before tempo).
@export var swipe_hit_time := 0.12
@export var swipe_gap := 0.25
## How long the phase-change roar lasts (it can't be hurt meanwhile).
@export var roar_time := 0.9

const WARN := Color(1.6, 0.5, 0.5)  # red wind-up glow, like the skeletons


## Freeze on one run frame (a stand-in pose until attack art exists).
func pose(frame: int) -> void:
	sprite.play(&"run")
	sprite.pause()
	sprite.frame = frame


## Slow to a stop (used while winding up or roaring, so hits don't make it slide).
func brake(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)


## Squash down while winding up: the "it's about to jump" cue.
func crouch(amount: float) -> void:
	body.scale.y = 1.0 - amount
