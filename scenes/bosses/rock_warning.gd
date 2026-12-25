class_name RockWarning
extends Node2D
## A red mark on the floor: a rock is about to land here (the Horned Giant's rockfall).
## After `delay` seconds it drops one Rock from above; the mark stays until that rock breaks.
## Made in code: RockWarning.spawn(level, floor_position, delay, height, damage, rock_scale)

const ROCK := preload("res://scenes/bosses/boulder.tscn")
const START_SPEED := 120.0  # px/s: the rock is already falling when it comes into view

var _left := 0.8  # seconds until the rock drops
var _height := 220.0
var _damage := 0.0
var _rock_scale := 1.0
var _rock: Rock
var _dropped := false


static func spawn(level: Node, at: Vector2, delay: float, height: float, damage: float, rock_scale: float) -> RockWarning:
	var mark := RockWarning.new()
	mark.position = at
	mark._left = delay
	mark._height = height
	mark._damage = damage
	mark._rock_scale = rock_scale
	level.add_child(mark)
	return mark


func _physics_process(delta: float) -> void:
	_left -= delta
	queue_redraw()
	if not _dropped and _left <= 0.0:
		_dropped = true
		_rock = ROCK.instantiate()
		_rock.scale = Vector2.ONE * _rock_scale
		_rock.setup(position + Vector2(0, -_height), Vector2(0, START_SPEED), _damage)
		get_parent().add_child(_rock)
	elif _dropped and not is_instance_valid(_rock):
		queue_free()  # it has landed


## Take the mark and its rock away at once (the giant is beaten: nothing may hurt you now).
func cancel() -> void:
	if is_instance_valid(_rock):
		_rock.queue_free()
	queue_free()


## A blinking flat ring, as wide as the rock, with grit trickling down onto it.
func _draw() -> void:
	var blink := 0.65 + 0.35 * sin(_left * 24.0)
	var half := 5.0 * _rock_scale + 5.0
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.3))  # squash circles into flat rings
	draw_circle(Vector2.ZERO, half, Color(0.95, 0.1, 0.05, 0.7 * blink))
	draw_arc(Vector2.ZERO, half, 0.0, TAU, 24, Color(1.0, 0.3, 0.15, blink), 3.0)
	draw_set_transform(Vector2.ZERO)
	for i in 4:
		var fall := fposmod(-_left * 1.6 + i * 0.27, 1.0)  # 0 = top, 1 = on the floor
		draw_rect(Rect2((i - 1.5) * 5.0, -60.0 * (1.0 - fall), 2, 3), Color(0.8, 0.75, 0.68, 0.9 * fall))
