@tool
class_name GuardGate
extends StaticBody2D
## An iron gate across the path that stays shut until its guards are beaten. Then it sinks
## into the ground and is gone for good (GameState flag "gate:<gate_id>").
##
## Its position is the BOTTOM-MIDDLE, on the floor. Solid like the level's tiles (physics
## layer 1, "world"), for enemies too. Drawn in code.
## It can never trap you: a guard that is missing or fell into a pit counts as beaten, and it
## opens for a knight who already stands behind it (an old save, or another way round).

const WIDTH := 16.0
## The knight stands at the gate when he is this close to it (px).
const NEAR := 64.0
## Behind the gate counts up to this far away, and this far above its foot (px).
const BEHIND := 120.0
const BEHIND_HEIGHT := 100.0
## A guard this far below the gate's foot (px) has fallen out of reach: he counts as beaten.
const FALLEN := 120.0
const GOLD := Color(1, 0.85, 0.5)

## Unique name, e.g. "chapel". Empty = it can't be remembered and is shut again on reload.
@export var gate_id := ""
## Beat all of these to open it. Keep them on the side you arrive from.
@export var guards: Array[Enemy] = []
## On = you arrive from its right side.
@export var from_right := false
## How tall the gate you see is (px). It should look too tall to jump.
@export var gate_height := 176.0:
	set(value):
		gate_height = value
		_update()
## How tall the unseen wall in it is (px): higher than a jump from any ledge nearby. In a
## cave: a little more than the height of the room.
@export var wall_height := 400.0:
	set(value):
		wall_height = value
		_update()
## How long it takes to sink into the ground (s).
@export var open_time := 0.7
@export var bar_color := Color(0.2, 0.19, 0.2)
@export var shine_color := Color(0.5, 0.47, 0.42)

var _shape: CollisionShape2D
var _prompt: Label
var _opening := false
var _sunk := 0.0  # 0 = shut, 1 = gone into the ground


func _ready() -> void:
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update()
	if Engine.is_editor_hint():
		return
	if gate_id == "":
		push_warning("GuardGate '%s' has no gate_id: it will be shut again after a reload" % name)
	elif GameState.has_flag(flag()):
		_opening = true  # opened on an earlier visit
		queue_free()
		return
	_prompt = Label.new()
	_prompt.name = "Prompt"  # Level draws a "Prompt" in front of the fog
	_prompt.text = "Beat the guards to open"
	_prompt.add_theme_font_size_override("font_size", 8)
	_prompt.add_theme_color_override("font_color", GOLD)
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 2)
	_prompt.visible = false
	add_child(_prompt)
	_prompt.position = Vector2(-_prompt.get_minimum_size().x / 2.0 + way() * -NEAR / 2.0, -104)


func flag() -> String:
	return "gate:" + gate_id


## +1 if you go through it to the right, -1 if to the left.
func way() -> float:
	return -1.0 if from_right else 1.0


func is_opening() -> bool:
	return _opening


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _opening:
		return
	var knight := get_tree().get_first_node_in_group("player") as Player
	var past := (knight.global_position.x - global_position.x) * way() if knight else -INF  # px beyond the gate
	var level_with := knight != null and absf(knight.global_position.y - global_position.y) <= BEHIND_HEIGHT
	if guards.all(_is_beaten) or (level_with and knight.is_on_floor() and past > WIDTH / 2.0 and past <= BEHIND):
		open()
		return
	_prompt.visible = level_with and past < 0.0 and past >= -NEAR


## (No type on `guard`: a guard that is gone from the game isn't an Enemy any more.)
func _is_beaten(guard) -> bool:
	return not is_instance_valid(guard) or guard.is_queued_for_deletion() or guard.machine.is_in(&"Dead") \
			or guard.global_position.y - global_position.y > FALLEN


func open() -> void:
	if _opening:
		return
	_opening = true
	_prompt.visible = false
	if gate_id != "":
		GameState.set_flag(flag())
		GameState.save()
	Sfx.play(self, Sfx.CRUMBLE, 0.8)
	for x in [-WIDTH, 0.0, WIDTH]:
		Spark.spawn(get_parent(), position + Vector2(x, -4), shine_color, 12.0)
	var tween := create_tween()
	tween.tween_method(_sink, 0.0, 1.0, open_time)
	tween.tween_callback(queue_free)


func _sink(amount: float) -> void:
	_sunk = amount
	queue_redraw()


func _update() -> void:
	if _shape == null:
		return
	_shape.shape.size = Vector2(WIDTH, wall_height)
	_shape.position = Vector2(0, -wall_height / 2.0)
	queue_redraw()


## Four thick bars with points on top, in front of dark iron plates, tied by crossbars, and
## a lock that glows red. While it sinks, everything moves down; what is below the floor is
## not drawn.
func _draw() -> void:
	var top := -gate_height * (1.0 - _sunk)
	if top + 16.0 < 0.0:
		draw_rect(Rect2(-15, top + 16, 30, -top - 16), Color(bar_color.darkened(0.55), 0.85))
	for x: float in [-17.0, -7.0, 2.0, 12.0]:
		draw_colored_polygon([Vector2(x - 2, top + 13), Vector2(x + 2.5, top), Vector2(x + 7, top + 13)], bar_color)
		draw_line(Vector2(x - 1, top + 12), Vector2(x + 2, top + 1), shine_color, 1.0)
		if top + 12 < 0.0:
			draw_rect(Rect2(x, top + 12, 5, -top - 12), bar_color)
			draw_rect(Rect2(x, top + 12, 1, -top - 12), shine_color)
	var y := top + 20.0
	while y < -7.0:
		draw_rect(Rect2(-20, y, 40, 7), bar_color.darkened(0.5))
		draw_rect(Rect2(-20, y, 40, 5), bar_color.lightened(0.05))
		draw_rect(Rect2(-20, y, 40, 1), shine_color)
		for x: float in [-16.0, -6.0, 3.0, 13.0]:
			draw_rect(Rect2(x, y + 2, 2, 2), shine_color)  # rivets
		y += 36.0
	var lock := top + gate_height - 34.0
	if lock < -13.0:
		draw_rect(Rect2(-10, lock - 10, 20, 21), bar_color.darkened(0.6))
		draw_rect(Rect2(-9, lock - 9, 18, 19), bar_color.lightened(0.14))
		draw_rect(Rect2(-9, lock - 9, 18, 1), shine_color)
		draw_circle(Vector2(0, lock), 6.5, Color(0.9, 0.2, 0.12, 0.35))
		draw_circle(Vector2(0, lock), 4.0, Color(1.0, 0.35, 0.2))
