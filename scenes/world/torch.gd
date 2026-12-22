@tool
class_name Torch
extends Node2D
## A wall torch for caves and catacombs: a small flickering flame and a soft pool of warm
## light on the wall behind it. Only a picture: it has no collision and does no damage.
## Its position is where the flame burns. Drawn in code, so it shows in the editor too.

## How far the light reaches (px).
@export var light_radius := 72.0:
	set(value):
		light_radius = value
		queue_redraw()
@export var light_color := Color(1.0, 0.62, 0.25, 0.34)
@export var flame_color := Color(1.0, 0.78, 0.35)
## How much the light breathes in and out (0 = steady).
@export var flicker := 0.12

var _time := 0.0
## Each torch flickers out of step with its neighbours.
var _phase := 0.0


func _ready() -> void:
	_phase = global_position.x * 0.37
	if Engine.is_editor_hint():
		return  # in the editor a new material would be saved into the scene with every torch
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD  # light adds to what is behind it
	material = add


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var breath := 1.0 + flicker * (sin(_time * 9.0 + _phase) * 0.6 + sin(_time * 23.0 + _phase * 2.0) * 0.4)
	# The pool of light: rings from wide and faint to small and bright.
	for i in 6:
		var part := 1.0 - i / 6.0
		draw_circle(Vector2.ZERO, light_radius * part * breath, Color(light_color, light_color.a / 6.0))
	# The bracket and the flame.
	draw_rect(Rect2(-1, 2, 2, 7), Color(0.16, 0.12, 0.1))
	draw_rect(Rect2(-3, 1, 6, 2), Color(0.22, 0.17, 0.13))
	var tip := Vector2(sin(_time * 13.0 + _phase) * 1.5, -7.0 * breath)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, 1), tip, Vector2(3, 1)]), flame_color)
	draw_colored_polygon(PackedVector2Array([Vector2(-1.5, 1), tip * 0.55, Vector2(1.5, 1)]), Color(1.0, 0.95, 0.75))
