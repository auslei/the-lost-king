@tool
class_name Barricade
extends StaticBody2D
## A low row of sharpened stakes across the path. It doesn't hurt; you just have to jump it,
## so you can't run or roll straight on. It also stops spears: good cover.
##
## Its position is the BOTTOM-MIDDLE, on the floor. Solid like the level's tiles (physics
## layer 1, "world"); soldiers and skeletons leap over it. Drawn in code.

## Keep it well under the knight's jump (72 px).
@export var size := Vector2(28, 26):
	set(value):
		size = value.max(Vector2(8, 8))
		_update()
@export var wood_color := Color(0.42, 0.29, 0.19)

var _shape: CollisionShape2D


func _ready() -> void:
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update()


func _update() -> void:
	if _shape == null:
		return
	_shape.shape.size = size
	_shape.position = Vector2(0, -size.y / 2.0)
	queue_redraw()


## Crossed stakes with pale points, and a beam that ties them together.
func _draw() -> void:
	var half := size.x / 2.0
	var x := -half + 2.0
	while x <= half - 2.0:
		_draw_stake(Vector2(x + 5.0, 0), Vector2(x - 4.0, -size.y - 4.0), wood_color.darkened(0.35))
		_draw_stake(Vector2(x - 5.0, 0), Vector2(x + 4.0, -size.y - 2.0), wood_color)
		x += (size.x - 4.0) / 2.0
	var beam := Rect2(-half - 2.0, -size.y * 0.5, size.x + 4.0, 5)
	draw_rect(beam.grow(1), wood_color.darkened(0.75))
	draw_rect(beam, wood_color.lightened(0.08))
	draw_rect(Rect2(beam.position, Vector2(beam.size.x, 1)), wood_color.lightened(0.35))


func _draw_stake(foot: Vector2, tip: Vector2, color: Color) -> void:
	var neck := tip.lerp(foot, 0.25)
	draw_line(foot, neck, color.darkened(0.7), 6.0)
	draw_line(foot, neck, color, 4.0)
	var side := (tip - foot).normalized().orthogonal() * 3.0
	draw_colored_polygon([neck - side, tip, neck + side], color.darkened(0.7))
	draw_colored_polygon([neck - side * 0.6, tip.lerp(neck, 0.15), neck + side * 0.6], Color(0.78, 0.66, 0.48))
