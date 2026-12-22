extends State
## Fire Skull at rest ("Hover"). Bobs where it was placed. Once it sees you it
## flies to a spot above you and off to one side, waits `swoop_cooldown`
## seconds there, then attacks (state "Swoop"). After a swoop it comes back
## here, so this is also how it drifts back up to hover height.

## How high (px) above the player's feet it floats while lining up a swoop.
@export var hover_height := 72.0
## How far (px) to the side of the player it floats while lining up a swoop.
@export var side_distance := 90.0
## It counts as "in place" (allowed to swoop) within this many px of its spot.
@export var ready_margin := 10.0
## Seconds it waits in place before each swoop — time for you to get ready.
@export var swoop_cooldown := 0.6
## The animation it plays while floating ("burn" for the Fire Skull, "fly" for the Crow).
@export var animation: StringName = &"burn"

var _home_y := NAN  # height it was placed at; returns there when it loses you
var _engaged := false
var _cooldown := 0.0
var _bob := 0.0


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	if is_nan(_home_y):
		_home_y = e.global_position.y
	_cooldown = swoop_cooldown
	e.set_color(e.normal_color())
	e.sprite.play(animation)


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_bob += delta
	_engaged = e.player_alive() and e.distance_to_player() < e.lose_range and (_engaged or e.can_see_player())
	var target := Vector2(e.home_x, _home_y)
	if _engaged:
		target = spot(e)
		e.face_player()
	var in_place := e.global_position.distance_to(target) <= ready_margin
	if _engaged and in_place:
		_cooldown -= delta
		if _cooldown <= 0.0:
			machine.change_to(&"Swoop")
			return
	var bobbing := Vector2(0, sin(_bob * 3.0) * 3.0)  # smaller than ready_margin
	e.velocity = (target + bobbing - e.global_position).limit_length(e.chase_speed)
	e.move_and_slide()


## Where it floats while engaged: above the player, on the side it's already on.
func spot(e: Enemy) -> Vector2:
	var p := e.player()
	var side := signf(e.global_position.x - p.global_position.x)
	if side == 0.0:
		side = 1.0
	return p.global_position + Vector2(side * side_distance, -hover_height)
