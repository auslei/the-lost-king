@tool
class_name OneWayPlatform
extends StaticBody2D
## A ledge you can jump up through from below and stand on.
## Hold Down and press Jump while standing on it to drop through.
##
## Its position is the TOP-LEFT corner; it reaches `width_tiles` tiles to the right.
## It sits on physics layer 6 ("platforms"): the player and walking enemies
## collide with it, nothing else does. "One-way" is a tick box on its
## CollisionShape2D: it only blocks things coming down onto it from above.
##
## Drawn in code (so it shows in the editor too): one 16 px piece of `texture`
## (`region`) repeated across the width.

const TILE := 16

@export var width_tiles := 4:
	set(value):
		width_tiles = maxi(value, 1)
		_update()
## The picture to repeat. Default: the highland tile sheet (its pixels are orders for the ground shader).
@export var texture: Texture2D = preload("res://assets/sprites/highland/tileset.png"):
	set(value):
		texture = value
		queue_redraw()
## Which 16 px piece of `texture` to repeat. Default: a grass-topped earth block.
@export var region := Rect2(80, 64, 16, 16):
	set(value):
		region = value
		queue_redraw()


func _ready() -> void:
	_update()


## Fits the collision to the width. (The shape is "local to scene", so each
## platform has its own copy and resizing one doesn't resize the others.)
func _update() -> void:
	var shape_node := get_node_or_null("Shape") as CollisionShape2D
	if shape_node:
		var w := width_tiles * TILE
		shape_node.shape.size = Vector2(w, 6)
		shape_node.position = Vector2(w / 2.0, 3)
	queue_redraw()


func _draw() -> void:
	if texture == null:
		return
	for i in width_tiles:
		draw_texture_rect_region(texture, Rect2(i * TILE, 0, TILE, region.size.y), region)
