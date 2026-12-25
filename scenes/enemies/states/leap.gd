extends State
## A leap: a short crouch (your warning), then a jump, then a moment to land.
## It hurts nobody. "Chase" asks wants_to_start(), which says yes when:
##   - the knight jumps over it          → it goes straight up in front of him
##   - the knight stands on a ledge      → up to him, at most `leap_height` - 8 px higher
##   - a small gap or a low wall is in its way → over it, if there is ground beyond
## The landing is worked out before it leaves the ground, by trying the whole jump against
## the level's walls. No safe landing = no leap, so it never jumps into a pit or a wall.

@export var crouch_time := 0.18
@export var land_time := 0.15
## Seconds before it can leap again.
@export var pause_between := 1.8
## The furthest a leap goes sideways (px), and the fastest (px/s).
@export var max_distance := 96.0
@export var max_speed := 190.0
## It goes up in front of a knight who jumps towards it from within this many px.
@export var intercept_range := 72.0

## A knight less than this much higher (px) is on the same level.
const SAME_LEVEL := 12.0
## The lowest hop, and how far a leap rises above the place it lands on (px).
const LOWEST_HOP := 40.0
const CLEARANCE := 20.0
## Never lands closer to the knight than this (px): both are solid.
const KEEP_CLEAR := 24.0
const STEP := 1.0 / 60.0
const HOP := Vector2.INF  # "no landing place: straight up"

enum Phase { CROUCH, LEAP, LAND }
var _phase := Phase.CROUCH
var _time := 0.0
var _wait := 0.0
## Where it will land (world position), or HOP.
var _target := HOP
var _speed_x := 0.0


## Runs in every state (unlike physics_update), so the pause also counts while it walks.
func _physics_process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)


func wants_to_start() -> bool:
	var e: Enemy = actor
	var p := e.player() as Player
	if _wait > 0.0 or e.leap_height <= 0.0 or p == null or not e.is_on_floor():
		return false
	if _jumping_over(e, p):
		_target = HOP
		return true
	var higher := e.global_position.y - p.global_position.y
	var on_flat := e.get_floor_normal().y < -0.99  # on a slope it just walks up to him
	if p.is_on_floor() and higher > SAME_LEVEL and higher <= e.leap_height - 8.0 and on_flat:
		_target = _find_landing(e, p, p.global_position.y, 4.0, false)
	elif e.ledge_ahead(e.facing()) or (e.is_on_wall() and e.get_wall_normal().x * e.facing() < 0.0):
		_target = _find_landing(e, p, e.global_position.y, 16.0, true)
	else:
		return false
	if _target == HOP:
		_wait = 0.15  # nowhere to land: look again in a moment, not every frame
		return false
	return true


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_phase = Phase.CROUCH
	_time = 0.0
	e.velocity.x = 0.0
	e.sprite.pause()
	e.sprite.scale = Vector2(1.1, 0.8)  # squashed down towards its feet


func exit() -> void:
	var e: Enemy = actor
	_wait = pause_between
	if _phase == Phase.LEAP:
		e.set_solid(e.solid)
	e.sprite.scale = Vector2.ONE
	e.sprite.play()


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	match _phase:
		Phase.CROUCH:
			if _time >= crouch_time and not _take_off(e):
				machine.change_to(&"Chase")  # pushed out of place meanwhile: the way is no longer safe
				return
		Phase.LEAP:
			e.velocity.x = _speed_x
			if _time > 0.1 and e.is_on_floor():
				_phase = Phase.LAND
				_time = 0.0
				e.set_solid(e.solid)
				_speed_x = 0.0
				e.velocity.x = 0.0
				e.sprite.scale = Vector2(1.06, 0.9)
		Phase.LAND:
			if _time >= land_time:
				machine.change_to(&"Chase")
				return
	e.apply_gravity(delta)
	e.move_and_slide()


func _take_off(e: Enemy) -> bool:
	var velocity := Vector2(0, -_rise_speed(e.leap_height))
	if _target != HOP:
		velocity = _launch(e, _target)
		if velocity == Vector2.ZERO:
			return false
		e.set_solid(false)  # a knight in the way can't knock him down into the gap
	_phase = Phase.LEAP
	_time = 0.0
	_speed_x = velocity.x
	e.velocity = velocity
	e.sprite.scale = Vector2(0.95, 1.05)
	Sfx.play(e, Sfx.JUMP, 0.8)
	return true


## Is the knight in the air, on his way up and towards us?
func _jumping_over(e: Enemy, p: Player) -> bool:
	var to_us := signf(e.global_position.x - p.global_position.x)
	return not p.is_on_floor() and p.velocity.y < 0.0 and p.velocity.x * to_us > 20.0 \
		and e.distance_to_player() <= intercept_range and not p.machine.is_in(&"Hurt") \
		and absf(p.global_position.y - e.global_position.y) < e.leap_height


## The nearest spot with a floor at height `y` (give or take `slack` px) that a leap
## reaches safely. HOP = none. `across` = something is in our way (a gap or a low wall):
## the spot must lie beyond it, but not beyond the knight. Otherwise either side is fine.
func _find_landing(e: Enemy, p: Player, y: float, slack: float, across: bool) -> Vector2:
	var past_it := not across
	for distance in range(0, int(max_distance) + 1, 8):
		for side: float in ([e.facing()] if across else [e.facing(), -e.facing()]):
			var spot := Vector2(e.global_position.x + side * distance, y)
			spot.y = _floor_at(e, spot, slack)
			if spot.y == INF or _hits_wall(e, spot):
				past_it = true  # here is the gap or the wall: what comes after it will do
				continue
			if not past_it or absf(spot.x - p.global_position.x) < KEEP_CLEAR:
				continue
			if across and (p.global_position.x - spot.x) * side < 0.0:
				return HOP
			if _launch(e, spot) != Vector2.ZERO:
				return spot
	return HOP


## The height of the floor under BOTH feet at `spot`, or INF if there is none near its height.
func _floor_at(e: Enemy, spot: Vector2, slack: float) -> float:
	var floor_y := INF
	for foot: float in [-_half_size(e).x - 1.0, _half_size(e).x + 1.0]:
		var from := spot + Vector2(foot, -slack - 1.0)
		var ray := PhysicsRayQueryParameters2D.create(from, spot + Vector2(foot, slack + 1.0), 1 | 32)  # world + platforms
		var hit := e.get_world_2d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			return INF
		floor_y = minf(floor_y, hit.position.y)
	return floor_y


## The starting velocity for a leap that lands on `to`, or ZERO if there is no safe one.
## A low hop is tried first, then the highest leap.
func _launch(e: Enemy, to: Vector2) -> Vector2:
	var rise := e.global_position.y - to.y
	for apex: float in [clampf(rise + CLEARANCE, LOWEST_HOP, e.leap_height), e.leap_height]:
		var speed_y := -_rise_speed(apex)
		var path := _heights(speed_y, -rise)
		if path.is_empty():
			continue
		var speed_x := (to.x - e.global_position.x) / (path.size() * STEP)
		if absf(speed_x) > max_speed:
			continue
		# Standing right against a wall it first slides up along it and loses time: then full speed.
		for speed: float in [speed_x, max_speed * signf(speed_x)]:
			if _lands_safely(e, speed, path, to):
				return Vector2(speed, speed_y)
	return Vector2.ZERO


func _rise_speed(apex: float) -> float:
	return sqrt(2.0 * Enemy.GRAVITY * apex)


## Our height (px, down is +, 0 = here) on every frame of a leap, until it comes down to `end`.
func _heights(speed: float, end: float) -> PackedFloat32Array:
	var path := PackedFloat32Array()
	var y := 0.0
	for i in 120:
		y += speed * STEP
		speed = minf(speed + Enemy.GRAVITY * STEP, 400.0)
		path.append(y)
		if speed > 0.0 and y >= end:
			return path
	return PackedFloat32Array()


## Tries the whole leap, frame by frame: true if it bumps into no ceiling or wall on the way
## (sliding up along one is fine) and comes down on a floor at the height of `to`, no
## nearer than one step short of it.
func _lands_safely(e: Enemy, speed_x: float, path: PackedFloat32Array, to: Vector2) -> bool:
	var at := e.global_position
	var start_y := at.y
	for i in path.size() - 1:  # the last step is the landing itself
		at.y = start_y + path[i]
		var ahead := Vector2(at.x + speed_x * STEP, at.y)
		if not _hits_wall(e, ahead):
			at = ahead
		elif _hits_wall(e, at):
			return false
	return (to.x - at.x) * signf(speed_x) <= 8.0 and _floor_at(e, Vector2(at.x, to.y), 4.0) != INF


## Would our body be inside a wall with its feet at `spot`? (One-way platforms don't
## count: they let us through from below.)
func _hits_wall(e: Enemy, spot: Vector2) -> bool:
	var shape_node: CollisionShape2D = e.get_node("Collision")
	var box := RectangleShape2D.new()
	box.size = shape_node.shape.size - Vector2(1, 2)  # a hair smaller, so the floor we stand on doesn't count
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.collision_mask = 1
	query.transform = Transform2D(0.0, spot + shape_node.position)
	return not e.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _half_size(e: Enemy) -> Vector2:
	return (e.get_node("Collision") as CollisionShape2D).shape.size / 2.0
