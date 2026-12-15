class_name Spark
extends Node2D
## A burst of short lines flying outward, drawn in code (no image needed).
## Gold and big for a parry, small and blue for a block.
## Use: Spark.spawn(parent, position, color, size)

var color := Color.WHITE
var size := 12.0
var _progress := 0.0  # 0 → 1 over the effect's life

const RAYS := 8


static func spawn(parent: Node, at: Vector2, spark_color: Color, spark_size := 12.0) -> void:
	var s := Spark.new()
	s.color = spark_color
	s.size = spark_size
	s.position = at
	parent.add_child(s)
	var tween := s.create_tween()
	tween.tween_property(s, "_progress", 1.0, 0.18)
	tween.tween_callback(s.queue_free)


func _process(_delta: float) -> void:
	queue_redraw()  # ask Godot to call _draw() again with the new _progress


func _draw() -> void:
	var c := color
	c.a = 1.0 - _progress
	for i in RAYS:
		var dir := Vector2.RIGHT.rotated(TAU * i / RAYS + 0.3)
		var inner := dir * size * _progress * 0.6
		var outer := dir * size * (0.4 + _progress)
		draw_line(inner, outer, c, 1.0)
