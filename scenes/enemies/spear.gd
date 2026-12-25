class_name Spear
extends Rock
## The Spear Thrower's spear. Works like the hurler's Rock (hurts the knight once, can be
## blocked, a parry sends it back, breaks on walls and the floor), but it is light: it flies
## nearly straight, always point first. Drawn in code. Its hit zone is at the point.

const WOOD := Color(0.5, 0.34, 0.2)
const WOOD_DARK := Color(0.24, 0.15, 0.1)
const IRON := Color(0.82, 0.86, 0.9)


func _ready() -> void:
	super()
	rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	super(delta)
	rotation = velocity.angle()  # point first, also when it was parried back


func _draw() -> void:
	draw_line(Vector2(-24, 0), Vector2(6, 0), WOOD_DARK, 3.0)
	draw_line(Vector2(-23, 0), Vector2(6, 0), WOOD if color != PARRIED else PARRIED, 1.0)
	draw_colored_polygon([Vector2(4, -3), Vector2(13, 0), Vector2(4, 3)], WOOD_DARK)
	draw_colored_polygon([Vector2(5, -2), Vector2(12, 0), Vector2(5, 2)], IRON)


## Splinters.
func _puff() -> void:
	if not _parried:
		Spark.spawn(get_parent(), position, WOOD, 8.0)
