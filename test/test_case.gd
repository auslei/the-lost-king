class_name TestCase
extends RefCounted
## Base class for tests. Extend it, write methods named test_something().

var tree: SceneTree
var failures: Array[String] = []


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func assert_true(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func assert_near(actual: float, expected: float, tolerance: float, message: String) -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s (expected %.2f ± %.2f, got %.2f)" % [message, expected, tolerance, actual])


## Wait for a number of physics steps (each 1/60 s with --fixed-fps 60).
func step(frames: int) -> void:
	for i in frames:
		await tree.physics_frame


## A fake attack: a Hitbox with some damage, placed at `pos` (where the hit comes from).
func make_hit(parent: Node, damage: float, pos: Vector2) -> Hitbox:
	var hit := Hitbox.new()
	hit.damage = damage
	parent.add_child(hit)
	hit.global_position = pos
	return hit
