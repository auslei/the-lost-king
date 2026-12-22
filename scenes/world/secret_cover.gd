@tool
class_name SecretCover
extends Node2D
## Hides a secret room: until the room is opened, this draws plain rock over it, so the spot
## looks like solid ground. It lifts (a short fade) when its `wall` breaks, or when the
## knight steps inside (some rooms have a back way in). A room whose wall was broken on an
## earlier visit has no cover at all.
##
## Its position is the TOP-LEFT corner of the room; `size` is in px (use whole tiles).
## Make it one tile wider and taller than the room, so it also hides the room's far wall
## edge and the grass on its floor. Only a picture: it has no collision. Put it AFTER the
## room's contents in the scene tree, so it is drawn over them. Pickups lying in the room
## (a Treasure's glow) are hidden until it lifts. The rock comes from the ground material.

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
@export var texture: Texture2D = preload("res://assets/sprites/highland/tileset.png"):
	set(value):
		texture = value
		queue_redraw()
@export var region := Rect2(80, 80, 16, 16):
	set(value):
		region = value
		queue_redraw()

## The knight's body, measured from the feet (px): any part of it inside the cover lifts it.
const KNIGHT_BODY := Rect2(-8, -52, 16, 52)

var _lifting := false
## Pickups in the room that we hid, shown again when the cover lifts.
var _hidden: Array[Node2D] = []


func _ready() -> void:
	material = preload("res://scenes/fx/ground_material.tres")
	if Engine.is_editor_hint():
		return
	if wall == null:
		# Still a cover (it lifts when the knight steps in), but say so: it was probably forgotten.
		push_warning("SecretCover '%s' has no wall: it only lifts when the knight steps inside" % name)
	elif not is_instance_valid(wall) or wall.is_queued_for_deletion() \
			or (wall.wall_id != "" and GameState.has_flag(wall.flag())):
		queue_free()  # opened on an earlier visit
		return
	else:
		wall.broken.connect(reveal)


## Hides the pickups lying inside the cover's box (they are drawn in front of everything).
## Called every step while covered: a Treasure puts its pickup down a moment after loading.
func _hide_pickups() -> void:
	var box := Rect2(global_position, size)
	for node in get_parent().get_children():
		if node is Pickup and node.visible and box.has_point(node.global_position):
			node.visible = false
			_hidden.append(node)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _lifting:
		return
	_hide_pickups()
	var player := get_tree().get_first_node_in_group("player") as Node2D
	# The knight is drawn in front of the cover, so lift it as soon as any part of them is inside.
	if player and Rect2(global_position, size).intersects(Rect2(player.global_position + KNIGHT_BODY.position, KNIGHT_BODY.size)):
		reveal()


## Fades the cover away and removes it.
func reveal() -> void:
	if _lifting:
		return
	_lifting = true
	for node in _hidden:
		if is_instance_valid(node):
			node.visible = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fade_time)
	tween.tween_callback(queue_free)


func _draw() -> void:
	if texture == null:
		return
	# See-through in the editor, so the room can still be worked on.
	var tint := Color(1, 1, 1, 0.6) if Engine.is_editor_hint() else Color.WHITE
	for x in range(0, int(size.x), TILE):
		for y in range(0, int(size.y), TILE):
			draw_texture_rect_region(texture, Rect2(x, y, TILE, TILE), region, tint)
