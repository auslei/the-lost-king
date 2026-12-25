extends State
## The Crag Ram's attack: a long straight charge, in three phases:
##   WIND-UP (paws the ground + red glow, the enemy's `telegraph_time`) — your cue
##   → CHARGE (runs straight ahead at the enemy's `chase_speed`, up and down slopes
##     too; the horns hurt and throw you back)
##   → RECOVER (skids to a stop and catches its breath for `recover_time`).
## How a charge ends:
##   - it runs into a WALL  → the "Stagger" state (dazed: your next hit is a critical)
##   - it reaches a ledge, or has run `charge_distance` → it just stops (RECOVER)
## While charging the ram is not solid, so a well-timed roll takes you through it.
## (The node is called "Chase" in the ram's scene: that is the state Patrol and
## Stagger switch to when a mob has seen you.)

## The furthest one charge goes (px).
@export var charge_distance := 420.0
## How fast the knight is thrown back by the horns (px/s), and how high (px/s).
@export var throw_back := 260.0
@export var throw_up := 140.0
## How quickly it gets up to speed, and how quickly it skids to a stop (px/s per second).
@export var acceleration := 1400.0
@export var braking := 900.0

const WARN := Color(1.0, 0.35, 0.35)

enum Phase { WINDUP, CHARGE, RECOVER }
var _phase := Phase.WINDUP
var _time := 0.0
var _direction := 1.0
var _run := 0.0  # px charged so far


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_phase = Phase.WINDUP
	_time = 0.0
	e.face_player()
	e.velocity.x = 0.0
	e.sprite.play(&"paw")
	e.set_color(WARN)
	e.hitbox.landed.connect(_on_landed)


func exit() -> void:
	var e: Enemy = actor
	e.hitbox.landed.disconnect(_on_landed)
	e.hitbox.deactivate()
	e.set_color(e.normal_color())
	e.set_solid(e.solid)


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	match _phase:
		Phase.WINDUP:
			if e.spares(e.player()):  # he grabbed a ladder: let it go
				machine.change_to(&"Patrol")
				return
			e.face_player()  # it keeps its eyes on you until it goes
			if _time >= e.telegraph_time:
				_start_charge(e)
			e.apply_gravity(delta)
			e.move_and_slide()
		Phase.CHARGE:
			_charge(e, delta)
		Phase.RECOVER:
			e.velocity.x = move_toward(e.velocity.x, 0.0, braking * delta)
			e.keep_off_ledges()  # the skid mustn't carry it over an edge
			e.apply_gravity(delta)
			e.move_and_slide()
			if _time >= e.recover_time:
				# Still close: paw and charge again. Lost you: back to pacing.
				var again := e.player_alive() and not e.spares(e.player()) and e.distance_to_player() <= e.lose_range \
						and absf(e.player().global_position.y - e.global_position.y) <= e.detect_height  # not on another level of the mountain
				machine.change_to(&"Chase" if again else &"Patrol")


func _start_charge(e: Enemy) -> void:
	_phase = Phase.CHARGE
	_run = 0.0
	_direction = e.facing()
	e.set_color(e.normal_color())
	e.set_solid(false)  # it runs through the knight, not into him
	e.hitbox.activate(e.attack_damage)
	e.sprite.play(&"run")
	Sfx.play(e, Sfx.SNORT)


func _charge(e: Enemy, delta: float) -> void:
	if e.spares(e.player()):
		e.hitbox.deactivate()  # too late to stop, but the horns no longer hurt him
	e.velocity.x = move_toward(e.velocity.x, _direction * e.chase_speed, acceleration * delta)
	var at_ledge := e.keep_off_ledges()
	e.apply_gravity(delta)
	var before := e.global_position.x
	e.move_and_slide()
	_run += absf(e.global_position.x - before)
	# A slope is floor, not a wall (see Enemy's `steepest_floor`), so this is a real wall.
	if e.is_on_wall() and e.get_wall_normal().x * _direction < 0.0:
		e.velocity.x = 0.0
		Sfx.play(e, Sfx.IMPACT)
		machine.change_to(&"Stagger")
	elif at_ledge or _run >= charge_distance:
		_phase = Phase.RECOVER
		_time = 0.0
		e.hitbox.deactivate()
		e.set_solid(e.solid)
		e.sprite.play(&"skid")


## The horns connected. A knight who took the hit (he is now in his "Hurt" state)
## is thrown further than a normal hit would; a blocked hit is not.
func _on_landed(hurtbox: Hurtbox) -> void:
	var target := hurtbox.owner as Player
	if target and target.machine.is_in(&"Hurt"):
		target.velocity = Vector2(_direction * throw_back, -throw_up)
