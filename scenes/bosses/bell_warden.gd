class_name BellWarden
extends Boss
## The Bell Warden: a slow, heavy boss who fights with a great bell on a chain.
##   Swing: winds up (red), then a wide bell arc in front of him. Long reach.
##   Slam:  lifts the bell overhead (a long wind-up), then smashes it down just
##          in front of him. Hurts a lot, but only close up, and he is open for long after.
##   Toll (phase 2 only): rings the bell; a shock wave runs along the ground both
##          ways. It can't be blocked: jump over it or roll through it.
## Every timing is divided by tempo(), so phase 2 is quicker everywhere.
##
## The swing uses the Enemy numbers in the Inspector: attack_range, attack_damage,
## telegraph_time, strike_time, lunge_speed, recover_time.

@export_group("Warden moves")
## Pause between moves (seconds, before tempo). He walks toward you meanwhile.
@export var move_cooldown := 1.0
## Slams (instead of swinging) only when you are this close...
@export var slam_range := 46.0
## ...and then only this often (0.5 = half the time); otherwise he swings.
@export_range(0.0, 1.0) var slam_chance := 0.5
@export var slam_damage := 48.0
## How long the bell hangs overhead before it comes down (seconds, before tempo).
@export var slam_windup := 1.0
## How long the slam can hurt once it lands.
@export var slam_hit_time := 0.15
## How long the bell stays stuck in the ground afterwards: your time to hit back.
@export var slam_recover := 1.3
## Phase 2: at least this many seconds between two tolls (before tempo).
@export var toll_cooldown := 5.0
## Phase 2: when you are close and a toll is ready, he tolls this often instead of
## swinging or slamming. When you are far away he always tolls (it is his only far move).
@export_range(0.0, 1.0) var toll_chance := 0.35
## How long he holds the bell up before striking it (seconds, before tempo).
@export var toll_windup := 0.8
@export var toll_recover := 0.9
@export var wave_damage := 22.0
## How fast the shock wave runs along the ground (px/s) and how far it gets.
@export var wave_speed := 200.0
@export var wave_distance := 380.0
## How long the phase-change roar lasts (he can't be hurt meanwhile).
@export var roar_time := 1.0

const WARN := Color(1.6, 0.5, 0.5)  # red wind-up glow, like the skeletons

## The slam has its own, smaller hit area (the swing uses `hitbox`).
@onready var slam_hitbox: Hitbox = $Body/SlamHitbox

## Seconds until he may toll again. Counted down while he walks (see WardenStalk).
var toll_wait := 0.0


## Freeze on one picture: pose(&"slam", 0) = the first frame of the slam strip.
func pose(animation: StringName, frame: int) -> void:
	sprite.play(animation)
	sprite.pause()
	sprite.frame = frame


## Slow to a stop (used while winding up or roaring, so hits don't make him slide).
func brake(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)


## The bell's sound: a deep clang (the parry sound, played low).
func ring(pitch := 0.45) -> void:
	Sfx.play(self, Sfx.PARRY, pitch)
