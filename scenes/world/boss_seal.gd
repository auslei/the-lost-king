@tool
class_name BossSeal
extends StaticBody2D
## An iron grate that bars a way round a boss. It is solid until its boss is beaten;
## then it is gone for good. Use it to close a side route (a well, a back tunnel), so the
## only way on is through the boss's fog gate.
##
## Its position is the TOP-LEFT corner; it is `size_tiles` tiles big.
## Solid like the level's tiles (physics layer 1, "world"). Drawn in code.

const TILE := 16

## The boss that must be beaten to open this.
@export var boss: Boss
@export var size_tiles := Vector2i(2, 1):
	set(value):
		size_tiles = Vector2i(maxi(value.x, 1), maxi(value.y, 1))
		_update()
@export var bar_color := Color(0.2, 0.19, 0.2)
@export var shine_color := Color(0.5, 0.47, 0.42)

var _shape: CollisionShape2D


func _ready() -> void:
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update()
	if Engine.is_editor_hint():
		return
	if boss == null or not is_instance_valid(boss) or boss.boss_id in GameState.defeated_bosses:
		queue_free()  # boss already beaten: the way is open
		return
	boss.died.connect(queue_free)


func _update() -> void:
	if _shape == null:
		return
	var size := Vector2(size_tiles * TILE)
	_shape.shape.size = size
	_shape.position = size / 2.0
	queue_redraw()


## A frame with upright bars, each with a thin bright edge.
func _draw() -> void:
	var size := Vector2(size_tiles * TILE)
	draw_rect(Rect2(0, 0, size.x, 3), bar_color)
	draw_rect(Rect2(0, size.y - 3, size.x, 3), bar_color)
	draw_rect(Rect2(0, 0, size.x, 1), shine_color)
	for x in range(1, int(size.x) - 2, 6):
		draw_rect(Rect2(x, 0, 3, size.y), bar_color)
		draw_rect(Rect2(x, 0, 1, size.y), shine_color)
