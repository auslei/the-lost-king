extends State
## Dark Ghost's teleport, in three phases:
##   VANISH (vanish animation) → HIDDEN (gone) → APPEAR (appear animation, next to you)
## then it shrieks ("Shriek"). It can't be hurt during any of this.

## Seconds the vanish animation plays.
@export var vanish_time := 0.6
## Seconds it stays invisible before reappearing.
@export var hidden_time := 0.8
## Seconds the appear animation plays.
@export var appear_time := 0.5
## How far (px) to the side of the player it reappears. Bigger = safer for you.
@export var appear_distance := 48.0
## How high (px) above the player's feet it reappears (about chest height).
@export var appear_height := 28.0

enum Phase { VANISH, HIDDEN, APPEAR }
var _phase := Phase.VANISH
var _time := 0.0


func enter(_msg := {}) -> void:
	var e: Enemy = actor
	_phase = Phase.VANISH
	_time = 0.0
	e.velocity = Vector2.ZERO
	e.hurtbox.invincible = true
	e.sprite.play(&"vanish")


func physics_update(delta: float) -> void:
	var e: Enemy = actor
	_time += delta
	match _phase:
		Phase.VANISH:
			if _time >= vanish_time:
				_phase = Phase.HIDDEN
				_time = 0.0
				e.sprite.visible = false
		Phase.HIDDEN:
			if _time >= hidden_time:
				_phase = Phase.APPEAR
				_time = 0.0
				if e.player_alive():
					e.global_position = appear_spot(e)
				e.face_player()
				e.sprite.visible = true
				e.sprite.play(&"appear")
		Phase.APPEAR:
			if _time >= appear_time:
				machine.change_to(&"Shriek")


## Next to the player, on a random side — the other side if a wall is in the way,
## right above them if both sides are blocked. If even that is blocked, it stays
## where it was. Never inside walls or floors.
func appear_spot(e: Enemy) -> Vector2:
	var p := e.player()
	var chest := p.global_position + Vector2(0, -appear_height)
	var side := 1.0 if randf() < 0.5 else -1.0
	var dirs := [Vector2(side, 0), Vector2(-side, 0), Vector2.UP]
	for dir in dirs:
		var spot: Vector2 = chest + dir * appear_distance
		if _can_appear(e, chest, spot, dir):
			return spot
	return e.global_position  # nowhere safe next to the player: stay put


## True if the way from `chest` to `spot` (plus a little margin) is open and the
## ghost's body would fit at `spot` without touching the world (layer 1).
func _can_appear(e: Enemy, chest: Vector2, spot: Vector2, dir: Vector2) -> bool:
	var space := e.get_world_2d().direct_space_state
	var ray := PhysicsRayQueryParameters2D.create(chest, spot + dir * 16.0, 1)  # 1 = world
	if not space.intersect_ray(ray).is_empty():
		return false
	var body: CollisionShape2D = e.get_node("Collision")
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body.shape
	query.transform = Transform2D(0.0, spot + body.position)
	query.collision_mask = 1
	return space.intersect_shape(query, 1).is_empty()
