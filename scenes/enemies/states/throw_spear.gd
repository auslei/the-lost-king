extends "res://scenes/enemies/states/throw.gd"
## The Spear Thrower's ranged attack. Same rhythm as the hurler's (wind-up → throw → pause,
## see throw.gd), but a spear flies fast and nearly straight, and he only throws from a
## distance: "Chase" asks wants_to_start(). While he throws, his shield is down.

## He throws at a knight between these two distances (px). Closer: he fights like any soldier.
@export var min_range := 90.0
@export var max_range := 230.0
## ...and no more than this far above or below him (px).
@export var max_height_difference := 80.0
## How fast the spear flies (px/s). Slower = easier to dodge.
@export var spear_speed := 240.0
## Seconds after a throw before the next one. He walks closer meanwhile.
@export var pause_between := 1.4

const SPEAR := preload("res://scenes/enemies/spear.tscn")
## Frames of the soldier's "attack" animation: spear drawn back, and arm down again.
const WINDUP_FRAME := 1
const THROWN_FRAME := 3

var _wait := 0.0


## Runs in every state (unlike physics_update), so the pause also counts while he walks.
func _physics_process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)


func exit() -> void:
	super()
	_wait = pause_between


## A knight in range, in plain sight, and not on a ladder (he can't block or roll up there).
func wants_to_start() -> bool:
	var e: Enemy = actor
	var p := e.player() as Player
	if _wait > 0.0 or p == null or not e.is_on_floor() or p.machine.is_in(&"Climb"):
		return false
	var distance := e.distance_to_player()
	if distance < min_range or distance > max_range or absf(p.global_position.y - e.global_position.y) > max_height_difference:
		return false
	var ray := PhysicsRayQueryParameters2D.create(hand_position(e), p.global_position + Vector2(0, -aim_height), 1)
	return e.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## The knight grabbed a ladder during the wind-up: call the throw off.
func physics_update(delta: float) -> void:
	var p := actor.player() as Player
	if not _thrown and p and p.machine.is_in(&"Climb"):
		machine.change_to(&"Chase")
		return
	super(delta)


func _pose(e: Enemy, winding_up: bool) -> void:
	e.sprite.animation = &"attack"
	e.sprite.frame = WINDUP_FRAME if winding_up else THROWN_FRAME


func _missile() -> Rock:
	return SPEAR.instantiate()


func _flight_time(distance: float) -> float:
	return maxf(distance / spear_speed, 0.2)
