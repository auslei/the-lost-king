@tool
class_name SecretCover
extends Node2D
## Hides a secret room: until the room is opened, this draws plain rock over it, so the spot
## looks like solid ground. It lifts (a short fade) when its `wall` breaks, or when the
## knight steps inside (some rooms have a back way in). A room whose wall was broken on an
## earlier visit has no cover at all.
##
## Its position is the TOP-LEFT corner of the room; `size` is in px (use whole tiles).
## Only a picture: it has no collision. Put it AFTER the room's treasure in the scene tree,
## so it is drawn over it. The rock comes from the ground material, like the secret wall's.

const TILE := 16

## The wall that closes this room.
@export var wall: BreakableWall
@export var size := Vector2(64, 48):
	set(value):
		size = value
		queue_redraw()
## Seconds the cover takes to fade away.
@export var fade_time := 0.4
## The picture to repeat (one 16 px tile of the ground sheet; its pixels are orders for the ground shader).
@export var texture: Texture2D = preload("res://assets/sprites/highland/tileset.png")
@export var region := Rect2(80, 80, 16, 16)

var _lifting := false


func _ready() -> void:
	material = preload("res://scenes/fx/ground_material.tres")
	if Engine.is_editor_hint():
		modulate.a = 0.6  # see-through in the editor, so the room can still be worked on
		return
	if wall == null or not is_instance_valid(wall) or wall.is_queued_for_deletion():
		queue_free()  # opened on an earlier visit
		return
	wall.broken.connect(reveal)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _lifting:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	# The knight's position is at the feet: look a little above them.
	if player and Rect2(global_position, size).has_point(player.global_position + Vector2(0, -8)):
		reveal()


## Fades the cover away and removes it.
func reveal() -> void:
	if _lifting:
		return
	_lifting = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fade_time)
	tween.tween_callback(queue_free)


func _draw() -> void:
	if texture == null:
		return
	for x in range(0, int(size.x), TILE):
		for y in range(0, int(size.y), TILE):
			draw_texture_rect_region(texture, Rect2(x, y, TILE, TILE), region)
