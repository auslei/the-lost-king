class_name Rock
extends Orb
## The Rock Hurler's rock. Works like the ghost's Orb (hurts the knight once, can be
## blocked, a parry sends it back at double damage, breaks on walls and the floor),
## but gravity pulls it down, so it flies in an arc. Drawn in code: a small grey boulder.

## How hard it is pulled down (px/s per second). The Throw state reads this to aim.
@export var gravity := 600.0
## How fast it tumbles (turns per second).
@export var spin := 1.5

const STONE := Color(0.5, 0.5, 0.52)
const STONE_DARK := Color(0.27, 0.27, 0.31)
const STONE_LIGHT := Color(0.72, 0.72, 0.72)


func _ready() -> void:
	super._ready()
	# Whatever it breaks on (floor, wall or knight), leave a puff of grit.
	hitbox.body_entered.connect(func(_body): _puff())
	hitbox.landed.connect(func(_hurtbox): _puff())


func _physics_process(delta: float) -> void:
	velocity.y += gravity * delta
	rotation += spin * TAU * delta * signf(velocity.x)
	super._physics_process(delta)


## Parried: it flies back the way it came. Turning its speed straight round (not faster, as
## the Orb does) makes it retrace its own arc, so it lands on whoever threw it.
func on_parried() -> void:
	var back := -velocity
	super()
	velocity = back


func _draw() -> void:
	draw_circle(Vector2.ZERO, 5.0, STONE_DARK)
	draw_circle(Vector2(-0.5, -0.5), 4.0, STONE)
	draw_circle(Vector2(-1.5, -1.5), 1.5, STONE_LIGHT)
	draw_rect(Rect2(1, 1, 2, 1), STONE_DARK)  # a crack, so you can see it tumble


func _puff() -> void:
	if _parried:
		return  # a parry sends it back whole: nothing broke
	Spark.spawn(get_parent(), position, STONE_LIGHT, 8.0)
