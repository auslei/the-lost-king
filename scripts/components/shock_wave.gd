class_name ShockWave
extends Hitbox
## The Bell Warden's toll: a low wave that runs along the ground. It hurts whoever
## it passes through, once, and can't be blocked: jump over it or roll through it.
## It stops at a wall (or a slope) and fades out at the end of its run.
## Made in code: ShockWave.spawn(level, pos, direction, damage, speed, distance)

const SIZE := Vector2(18, 16)  # low enough to jump over

var _direction := 1.0  # -1 = runs left, +1 = right
var _speed := 200.0
var _left := 380.0  # px still to run
var _run := 380.0  # the whole run (for fading)


static func spawn(level: Node, pos: Vector2, direction: float, damage: float, speed: float, distance: float) -> ShockWave:
	var wave := ShockWave.new()
	wave.unblockable = true
	wave._direction = signf(direction)
	wave._speed = speed
	wave._left = distance
	wave._run = distance
	wave.collision_layer = 0
	wave.collision_mask = 8 | 1  # the player's hurtbox, and the world (to stop at walls)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	shape.position = Vector2(0, -SIZE.y / 2.0 - 2.0)  # 2 px above the floor, so the floor is not "a wall"
	wave.add_child(shape)
	wave.position = pos
	level.add_child(wave)
	wave.activate(damage)  # on for its whole life; a Hitbox hits each target once
	return wave


func _physics_process(delta: float) -> void:
	var step := _speed * delta
	position.x += _direction * step
	_left -= step
	if _left <= 0.0 or not get_overlapping_bodies().is_empty():
		queue_free()
		return
	super(delta)
	queue_redraw()


## A leaning crest with a pale edge that shrinks as the wave runs out.
func _draw() -> void:
	var strength := clampf(_left / _run * 2.0, 0.0, 1.0)
	var h := SIZE.y * (0.6 + 0.4 * strength)
	var d := _direction
	draw_colored_polygon([Vector2(-10 * d, 0), Vector2(8 * d, 0), Vector2(9 * d, -h)], Color(0.75, 0.85, 1.0, 0.55 * strength))
	draw_line(Vector2(8 * d, 0), Vector2(9 * d, -h), Color(1, 1, 1, 0.9 * strength), 2.0)
