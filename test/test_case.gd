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


## The knight starts with only the Lance. Call this at the top of before_each (before
## the player is made) for tests about switching weapons: it marks the greatsword and
## the daggers as found. (GameState is fetched by path: see _pickups below for why.)
func carry_all_weapons() -> void:
	var found: Array[String] = ["res://data/weapons/greatsword.tres", "res://data/weapons/daggers.tres"]
	tree.root.get_node("GameState").found_weapons = found


## Frees every music and menu-sound player on the tree root, so one test's audio can't be
## counted by the next. (In the silent test mode sounds never "finish" on their own.)
func clear_audio() -> void:
	for n in tree.root.get_children():
		if n is AudioStreamPlayer:
			n.free()


## A fake attack: a Hitbox with some damage, placed at `pos` (where the hit comes from).
func make_hit(parent: Node, damage: float, pos: Vector2) -> Hitbox:
	var hit := Hitbox.new()
	hit.damage = damage
	parent.add_child(hit)
	hit.global_position = pos
	return hit



## Pickups (scenes/world/pickup.gd) under `parent`. Not named by class: this base
## script compiles before the GameState autoload exists, and Pickup uses it.
func _pickups(parent: Node) -> Array:
	var script := load("res://scenes/world/pickup.gd")
	return parent.get_children().filter(func(c): return c.get_script() == script and not c.is_queued_for_deletion())


## What's lying on the ground under `parent`: {"ashes": n, "shard": n, "rare_shard": n, "red_sapphire": n, "blue_sapphire": n}.
func drops(parent: Node) -> Dictionary:
	var out := {"ashes": 0, "shard": 0, "rare_shard": 0, "red_sapphire": 0, "blue_sapphire": 0}
	for c in _pickups(parent):
		out[c.Kind.keys()[c.kind].to_lower()] += c.amount
	return out


## Picks up everything on the ground under `parent` (as if you walked over it).
func collect_drops(parent: Node) -> void:
	for c in _pickups(parent):
		c.give(c.kind, c.amount)
		c.queue_free()
