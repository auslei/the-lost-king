class_name AshPile
extends Area2D
## Your lost Ashes, glowing where you died. Walk into it to get them back.
## Made in code (no scene file): AshPile.spawn(level, position)

const RADIUS := 10.0
## The physics frame on which it looks for the floor: a new level's tiles are not solid at once.
const SETTLE_FRAME := 3
const GLOW := Color(1.0, 0.55, 0.2)

var _time := 0.0
var _frames := 0


static func spawn(level: Node, pos: Vector2) -> AshPile:
	var pile := AshPile.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	shape.position = Vector2(0, -RADIUS)
	pile.add_child(shape)
	pile.collision_layer = 0
	pile.collision_mask = 2  # only the player's body
	pile.position = pos
	level.add_child(pile)
	return pile


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## Once, at the start: a pile that hangs in the air comes down to the floor below. (The
## ground may have been lower or higher in the save it comes from.) Over a pit it stays.
func _physics_process(_delta: float) -> void:
	_frames += 1
	if _frames != SETTLE_FRAME:
		return
	var from := global_position - Vector2(0, 4)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 2000), 1 | 32)  # world + platforms
	var floor_below := get_world_2d().direct_space_state.intersect_ray(ray)
	if not floor_below.is_empty() and floor_below.position.y - global_position.y > 8.0:
		global_position.y = floor_below.position.y


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## A pulsing ember: three soft circles. _draw is Godot's "paint yourself" hook.
func _draw() -> void:
	var pulse := 0.75 + 0.25 * sin(_time * 4.0)
	draw_circle(Vector2(0, -6), 9.0 * pulse, Color(GLOW, 0.25))
	draw_circle(Vector2(0, -6), 5.0 * pulse, Color(GLOW, 0.6))
	draw_circle(Vector2(0, -6), 2.0, Color(1, 0.9, 0.6))


func _on_body_entered(body: Node) -> void:
	# A dead body falling onto an old pile must not pick it up: that would undo the death penalty.
	if not body is Player or body.health.is_dead():
		return
	var amount: int = GameState.dropped.get("amount", 0)
	GameState.recover_ashes()
	GameState.save()
	PopupText.spawn(body, "+%d ashes recovered" % amount, Color(1.0, 0.7, 0.4), Vector2(-40, -60))
	queue_free()
