@tool
class_name MusicZone
extends Area2D
## A part of a level with its own music (e.g. a village). Walk in: its `track`
## fades in. Walk out: the level's own music comes back.
## Its position is the TOP-LEFT corner; `size` is how far it reaches right and down.
## Must be a direct child of the level: the level decides what plays (`Level.update_music`).

@export var track: AudioStream
@export var size := Vector2(320, 240):
	set(value):
		size = value
		queue_redraw()

## Is the knight in the zone right now? The level reads this.
var inside := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return  # in the editor it is only a drawn box
	collision_layer = 0
	collision_mask = 2  # only the player's body
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size / 2.0
	add_child(shape)
	body_entered.connect(_on_body_changed.bind(true))
	body_exited.connect(_on_body_changed.bind(false))


## Is this point (in level coordinates) inside the box?
func contains(point: Vector2) -> bool:
	return Rect2(global_position, size).has_point(point)


func _on_body_changed(body: Node, entered: bool) -> void:
	if not body is Player or not is_inside_tree() or not body.is_inside_tree():
		return
	if not entered and contains(body.global_position):
		return  # still standing in the box: the level is closing, nobody walked out
	inside = entered
	var level := get_parent()
	if level.has_method("update_music"):
		level.update_music()


## Only in the editor: a faint box so you can line the zone up with the level.
func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.4, 1.0, 0.08))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.4, 1.0, 0.7), false, 2.0)
