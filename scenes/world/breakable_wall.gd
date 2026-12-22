@tool
class_name BreakableWall
extends StaticBody2D
## A wall that looks like the rest, with a faint crack for sharp eyes. Hit it
## `hits_to_break` times and it crumbles, opening the way (usually to a hidden room).
## It stays broken forever: a GameState flag "wall:<wall_id>" remembers it.
##
## Its position is the TOP-LEFT corner; it is `size_tiles` tiles big.
## Solid like the level's tiles (physics layer 1, "world"). Its Hurtbox sits on
## the enemy-hurtbox layer, so the player's attacks reach it; enemies' attacks
## don't (and only the player's hits count, see _on_hurt). Hitting it earns no Focus.

## Sent when the last hit lands and the wall crumbles.
signal broken

const TILE := 16
## How far (px) the wall wobbles sideways when hit.
const SHAKE := 2.0
const DUST := Color(0.55, 0.48, 0.42)

## How much brighter the wall flashes when a hit lands (1 = no flash).
@export var flash_brightness := 1.6
@export var size_tiles := Vector2i(2, 4):
	set(value):
		size_tiles = Vector2i(maxi(value.x, 1), maxi(value.y, 1))
		_update()
## The picture to repeat (one 16 px tile). Default: the highland tile sheet (its pixels are orders for the ground shader, which fills in rock).
@export var texture: Texture2D = preload("res://assets/sprites/highland/tileset.png"):
	set(value):
		texture = value
		queue_redraw()
@export var region := Rect2(80, 80, 16, 16):
	set(value):
		region = value
		queue_redraw()
## How dark the crack is (0 = no crack, 1 = black). Keep it faint: it is the only hint.
@export_range(0.0, 1.0) var crack_strength := 0.25:
	set(value):
		crack_strength = value
		queue_redraw()
@export var hits_to_break := 3
## Unique name, e.g. "cemetery_crypt". Empty = it can't be remembered and comes back on reload.
@export var wall_id := ""

var hits_taken := 0
## The wall's tint when it is not flashing (alpha -1 = not remembered yet).
var _plain_tint := Color(0, 0, 0, -1)
## Sideways wobble (px) while shaking after a hit; drawn, the collision doesn't move.
## The rock picture is laid by level position (it must match the ground), so only the
## wall's edges and crack can wobble: the wall also flashes brighter so the hit shows.
var _shake := 0.0:
	set(value):
		_shake = value
		if _plain_tint.a < 0.0:
			_plain_tint = self_modulate  # the wall's own tint, remembered at the first shake
		self_modulate = _plain_tint.lerp(_plain_tint * flash_brightness, absf(value) / SHAKE)
		self_modulate.a = _plain_tint.a
		queue_redraw()


func _ready() -> void:
	_update()
	if Engine.is_editor_hint():
		return
	if wall_id == "":
		push_warning("BreakableWall '%s' has no wall_id: it will come back after a reload" % name)
	elif GameState.has_flag(flag()):
		queue_free()  # broken on an earlier visit
		return
	$Hurtbox.hurt.connect(_on_hurt)


func flag() -> String:
	return "wall:" + wall_id


func _on_hurt(hit: Hitbox) -> void:
	if not hit.owner is Player or hits_taken >= hits_to_break:
		return
	hits_taken += 1
	var size := Vector2(size_tiles * TILE)
	Spark.spawn(get_parent(), hit.global_position, DUST, 10.0)
	if hits_taken < hits_to_break:
		var tween := create_tween()
		tween.tween_property(self, "_shake", SHAKE, 0.03)
		tween.tween_property(self, "_shake", -SHAKE, 0.06)
		tween.tween_property(self, "_shake", 0.0, 0.03)
		return
	# Crumble: a dust cloud over the whole wall, then it's gone for good.
	for i in 6:
		var at := Vector2(randf() * size.x, randf() * size.y)
		Spark.spawn(get_parent(), global_position + at, DUST, 16.0)
	Sfx.play(self, Sfx.KILL, 0.5)
	$Shape.set_deferred("disabled", true)
	if wall_id != "":
		GameState.set_flag(flag())
		GameState.save()
	broken.emit()  # after the flag is set, so listeners can ask the save
	queue_free()


## Fits the collision shape and the hurtbox to the size.
func _update() -> void:
	var size := Vector2(size_tiles * TILE)
	for path in ["Shape", "Hurtbox/Shape"]:
		var shape_node := get_node_or_null(path) as CollisionShape2D
		if shape_node:
			shape_node.shape.size = size
			shape_node.position = size / 2.0
	queue_redraw()


func _draw() -> void:
	var size := Vector2(size_tiles * TILE)
	if texture:
		for x in size_tiles.x:
			for y in size_tiles.y:
				draw_texture_rect_region(texture, Rect2(_shake + x * TILE, y * TILE, TILE, TILE), region)
	# The crack: a thin dark zigzag down the middle, easy to miss.
	var crack := Color(0, 0, 0, crack_strength)
	var points := PackedVector2Array()
	var steps := size_tiles.y * 2
	for i in steps + 1:
		var zig := 2.0 if i % 2 == 0 else -2.0
		points.append(Vector2(_shake + size.x * 0.5 + zig, size.y * (0.15 + 0.7 * i / float(steps))))
	draw_polyline(points, crack, 1.0)
	draw_line(points[1], points[1] + Vector2(4, 3), crack, 1.0)  # a small branch
