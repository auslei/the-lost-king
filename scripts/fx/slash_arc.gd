class_name SlashArc
extends Node2D
## The heavy attack's chop: a bright arc sweeping from over your head, out in
## front, down to the ground. Drawn in code (no image needed).
## Add it to the player's Body so it flips with the way you face.
## Use: SlashArc.spawn(body, reach, color)

var reach := 50.0
var color := Color.WHITE
var _progress := 0.0  # 0 → 1 over the effect's life

## How long the sweep lasts (s). Short: it should feel like a snap.
const TIME := 0.16
## The arc's centre: just in front of the chest (y = 0 is at the feet, -y is up).
const CENTRE := Vector2(6, -28)
## How far the arc reaches up and down from the centre (px).
const HALF_HEIGHT := 28.0
## Line segments in the arc; more = smoother curve.
const STEPS := 14


static func spawn(body: Node2D, arc_reach: float, arc_color: Color) -> void:
	var s := SlashArc.new()
	s.reach = arc_reach
	s.color = arc_color
	body.add_child(s)
	var tween := s.create_tween()
	tween.tween_property(s, "_progress", 1.0, TIME)
	tween.tween_callback(s.queue_free)


func _process(_delta: float) -> void:
	queue_redraw()  # ask Godot to call _draw() again with the new _progress


## A point on the arc. angle -PI/2 = straight up, 0 = straight ahead, PI/2 = down.
func _point(angle: float) -> Vector2:
	var width := maxf(reach - CENTRE.x, 1.0)
	return CENTRE + Vector2(cos(angle) * width, sin(angle) * HALF_HEIGHT)


func _draw() -> void:
	# The blade's tip sweeps from top to bottom; a fading tail follows it.
	var tip := lerpf(-PI / 2.0, PI / 2.0, minf(_progress * 1.6, 1.0))
	var tail := maxf(-PI / 2.0, tip - PI * 0.7)
	var fade := 1.0 - _progress * _progress
	for i in STEPS:
		var a0 := lerpf(tail, tip, float(i) / STEPS)
		var a1 := lerpf(tail, tip, float(i + 1) / STEPS)
		var c := color
		c.a = fade * float(i + 1) / STEPS  # brighter near the tip
		draw_line(_point(a0), _point(a1), c, 1.0 + 2.0 * float(i) / STEPS)
