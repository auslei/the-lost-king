@tool
class_name Ladder
extends Area2D
## A wooden ladder. Up (or stick up) at it grabs it and climbs; Down while
## standing on its top climbs down. Jump lets go. See the player's Climb state.
##
## Its position is the TOP-MIDDLE: place it at the floor (or platform) it leads
## up to, in the middle of a tile column. It hangs `height_tiles` tiles down.
## A ladder's top should be a one-way platform (scenes/world/platform.tscn) or a
## gap in the floor at least one tile wide: climbing passes through platforms,
## not through solid tiles.
##
## There is no ladder art in the packs, so it is drawn in code: two rails and a
## rung every 8 px.

const TILE := 16
const WIDTH := 16.0
## How far (px) from the ladder's middle the player's middle can be to grab it.
const GRAB_REACH := 8.0
## Standing this close (px) to the top counts as "on the top" for Down.
const TOP_SNAP := 4.0

const RAIL := Color(0.33, 0.22, 0.15)
const RUNG := Color(0.45, 0.31, 0.2)
const SHADOW := Color(0.1, 0.06, 0.07)

@export var height_tiles := 6:
	set(value):
		height_tiles = maxi(value, 1)
		_update()


func _ready() -> void:
	add_to_group("ladders")
	_update()


func height() -> float:
	return height_tiles * TILE


## World y of the ladder's foot.
func bottom() -> float:
	return global_position.y + height()


## The ladder the player can grab right now, or null. Up grabs from anywhere
## along it; Down only from standing on its top.
static func grabbable(p: Player) -> Ladder:
	if p.ladder_cooldown > 0.0:
		return null
	var up := Input.is_action_pressed("move_up")
	var down := Input.is_action_pressed("move_down")
	if up == down:
		return null
	for ladder in p.get_tree().get_nodes_in_group("ladders"):
		if ladder.can_grab(p.global_position, up, p.is_on_floor()):
			return ladder
	return null


## `feet` = the player's position (their feet).
func can_grab(feet: Vector2, up: bool, on_floor: bool) -> bool:
	if absf(feet.x - global_position.x) > GRAB_REACH:
		return false
	var top := global_position.y
	if up:
		return feet.y > top + 1.0 and feet.y <= bottom() + 2.0
	return on_floor and absf(feet.y - top) <= TOP_SNAP


func _update() -> void:
	var shape_node := get_node_or_null("Shape") as CollisionShape2D
	if shape_node:
		shape_node.shape.size = Vector2(WIDTH, height())
		shape_node.position = Vector2(0, height() / 2.0)
	queue_redraw()


func _draw() -> void:
	var h := height()
	# Rungs first, so the rails sit on top of them.
	var y := 4.0
	while y < h:
		draw_rect(Rect2(-6, y + 1, 12, 1), SHADOW)
		draw_rect(Rect2(-6, y - 1, 12, 2), RUNG)
		y += 8.0
	for x in [-7.0, 5.0]:
		draw_rect(Rect2(x, 0, 2, h), RAIL)
		draw_rect(Rect2(x + 2, 0, 1, h), SHADOW)
