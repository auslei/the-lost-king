@tool
class_name Rockfall
extends StaticBody2D
## A heap of boulders that blocks a path until somebody gives you a quest; then it is
## gone for good. (The quest is what the save file remembers, so this needs no flag.)
##
## Its position is the TOP-LEFT corner; it is `size_tiles` tiles big. On a slope, let the
## bottom reach into the ground: put it above `Ground` in the scene tree and the ground hides it.
## Solid like the level's tiles (physics layer 1, "world"). Drawn in code.

const TILE := 16

## The id of the quest that opens the way (see Quests).
@export var quest := ""
## Make it at least 8 tiles tall: the knight jumps 4.5.
@export var size_tiles := Vector2i(5, 8):
	set(value):
		size_tiles = Vector2i(maxi(value.x, 1), maxi(value.y, 1))
		_update()
@export var rock_color := Color(0.42, 0.4, 0.35)

var _shape: CollisionShape2D


func _ready() -> void:
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update()
	if Engine.is_editor_hint():
		return
	GameState.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if Quests.state(quest) != "unknown":
		queue_free()


func _update() -> void:
	if _shape == null:
		return
	var size := Vector2(size_tiles * TILE)
	_shape.shape.size = size
	_shape.position = size / 2.0
	queue_redraw()


## Rows of boulders from the top down, so that the lower ones lie in front. The top rows are
## narrower: a heap, not a wall. (The solid part is the whole box; nobody can jump that high.)
func _draw() -> void:
	var size := Vector2(size_tiles * TILE)
	var random := RandomNumberGenerator.new()
	random.seed = 11  # the same heap every time
	var y := 9.0
	while y < size.y + 8.0:
		var down := minf(y / size.y, 1.0)  # 0 at the top, 1 at the bottom
		var left := lerpf(size.x * 0.35, 0.0, minf(down * 2.0, 1.0))
		var right := lerpf(size.x * 0.75, size.x + 2.0, minf(down * 2.5, 1.0))
		draw_rect(Rect2(left + 8, y - 4, right - left - 16, 18), rock_color.darkened(0.75))  # the dark between them
		var x := left
		while x < right - 8.0:
			var half := Vector2(random.randf_range(11.0, 19.0), random.randf_range(9.0, 13.0))
			half.x = minf(half.x, (right - x) / 2.0 + 2.0)
			_draw_boulder(Vector2(x + half.x, y + random.randf_range(-3.0, 3.0)), half, random)
			x += half.x * 1.7
		y += 15.0


## One block of stone: a dark rim, the shaded front, and a top that catches the light.
func _draw_boulder(middle: Vector2, half: Vector2, random: RandomNumberGenerator) -> void:
	var color := rock_color.darkened(random.randf_range(0.0, 0.3))
	var edge := func(x: float, y: float) -> Vector2:  # a corner, moved a little at random
		return (middle + half * Vector2(x + random.randf_range(-0.15, 0.15), y + random.randf_range(-0.15, 0.15))).round()
	var a: Vector2 = edge.call(-1.0, -0.1)
	var b: Vector2 = edge.call(-0.55, -0.95)
	var c: Vector2 = edge.call(0.5, -0.95)
	var d: Vector2 = edge.call(1.0, -0.2)
	var e: Vector2 = edge.call(0.8, 0.85)
	var f: Vector2 = edge.call(-0.75, 0.9)
	var fold: Vector2 = edge.call(0.25, -0.15)  # where the top meets the two front faces
	draw_colored_polygon([a, b, c, d, e, f], color)
	draw_colored_polygon([a, b, c, d, fold], color.lightened(0.22))
	draw_colored_polygon([fold, d, e, edge.call(0.2, 0.85)], color.darkened(0.25))
	draw_line(a, fold, color.lightened(0.38), 1.0)
	draw_polyline([a, b, c, d, e, f, a], rock_color.darkened(0.78), 1.5)
