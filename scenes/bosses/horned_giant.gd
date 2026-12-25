class_name HornedGiant
extends Boss
## The Horned Giant: a huge, ram-horned brute on the summit.
##   Charge: crouches (red), then runs straight ahead, horns first. It can't be blocked:
##           roll through it. If he runs into a wall he is stunned for a good while.
##   Slam:   lifts both fists (a long wind-up), then smashes them down just in front of
##           him. Short reach, and he is wide open afterwards. Block, parry or step back.
##   Throw:  far away only: lobs a boulder at you. A parry sends it back to him.
##   Rockfall (phase 2 only): the same pound as the slam, and then rocks drop around you.
##           Red marks on the floor show where: stand between them.
## Every timing is divided by tempo(), so phase 2 is quicker everywhere.
##
## The charge uses the Enemy numbers in the Inspector: attack_damage, telegraph_time
## (the wind-up) and recover_time (catching his breath when he hit nothing).

@export_group("Giant moves")
## Pause between moves (seconds, before tempo). He walks toward you meanwhile.
@export var move_cooldown := 1.0
## This far away (px) or farther he charges or throws; nearer, he walks up to slam.
@export var far_range := 140.0
## Far away: how often he throws a boulder instead of charging (0.5 = half the time).
@export_range(0.0, 1.0) var throw_chance := 0.5
## If you keep out of his reach for this long after the pause (seconds), he charges.
@export var patience := 1.5

@export_group("Charge")
@export var charge_speed := 330.0
## How quickly he gets up to speed, and skids to a stop (px/s per second).
@export var charge_acceleration := 1400.0
## The furthest one charge goes (px); a wall ends it sooner.
@export var charge_distance := 520.0

@export_group("Slam")
## Slams when you are this close (px).
@export var slam_range := 40.0
@export var slam_damage := 50.0
## How long the fists hang overhead before they come down (seconds, before tempo).
@export var slam_windup := 1.0
## How long the slam can hurt once it lands.
@export var slam_hit_time := 0.15
## How long he stays bent over afterwards: your time to hit back.
@export var slam_recover := 1.4

@export_group("Throw")
@export var boulder_damage := 28.0
## How many times bigger than the Rock Hurler's rock.
@export var boulder_scale := 3.0
## How long he holds the boulder overhead (seconds, before tempo).
@export var throw_windup := 0.9
## The shortest pause after a throw. He also waits to see his boulder land...
@export var throw_recover := 0.8
## ...but never longer than this.
@export var throw_watch_time := 2.4
## How long the boulder is in the air. Longer = a higher, slower lob.
@export var boulder_flight_time := 1.0

@export_group("Rockfall (phase 2)")
## At least this many seconds of walking between two rockfalls (before tempo).
@export var rockfall_cooldown := 4.0
## How many rocks fall. The first one always drops where you stand.
@export var rock_count := 5
## Distance between two rocks (px). The knight is 14 wide and a rock about 20, so
## anything over 40 leaves a gap to stand in.
@export var rock_spacing := 64.0
@export var rock_damage := 24.0
## How long a red mark shows on the floor before its rock starts to fall (seconds).
@export var rock_warning_time := 0.8
## How high above the floor the rocks appear (px). Keep it above the screen's top edge.
@export var rock_height := 220.0
@export var rock_scale := 2.0

@export_group("Roar")
## How long the phase-change roar lasts (he can't be hurt meanwhile).
@export var roar_time := 1.0

const WARN := Color(1.6, 0.5, 0.5)  # red wind-up glow, like the other bosses

## The fists have their own hit area (the charge uses `hitbox`).
@onready var slam_hitbox: Hitbox = $Body/SlamHitbox

## Seconds until the next rockfall may come. Counted down while he walks (see giant_stalk.gd).
var rockfall_wait := 0.0


func _ready() -> void:
	super()
	hitbox.unblockable = true  # no shield stops a charging giant


## Slow to a stop (used while winding up, skidding or roaring).
func brake(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, charge_acceleration * delta)
