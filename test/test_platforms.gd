extends TestCase
## One-way platforms (scenes/world/platform.tscn): jump up through, land on top,
## Down + Jump drops through, enemies stand on them.
## World: a solid floor with its top at y = 0, and a 4-tile platform from
## x = -32 to 32 with its top at y = -48.

const ACTIONS := ["move_left", "move_right", "move_down", "jump"]
const PLATFORM_Y := -48.0

var world: Node2D
var player: Player
var platform: OneWayPlatform


func before_each() -> void:
	world = Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(800, 32)
	shape.shape = rect
	shape.position = Vector2(0, 16)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	platform = load("res://scenes/world/platform.tscn").instantiate()
	platform.position = Vector2(-32, PLATFORM_Y)
	world.add_child(platform)
	player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(0, 0)
	world.add_child(player)
	tree.root.add_child(world)
	await step(10)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	world.queue_free()
	await step(1)


## Puts the player on top of the platform and lets them settle.
func _stand_on_platform() -> void:
	player.global_position = Vector2(0, PLATFORM_Y)
	player.velocity = Vector2.ZERO
	await step(10)


func test_platform_sits_on_its_own_layer_and_sizes_to_width() -> void:
	assert_true(platform.collision_layer == 32, "platforms are on layer 6 (value 32)")
	assert_true(player.get_collision_mask_value(6), "player collides with platforms")
	var shape: RectangleShape2D = platform.get_node("Shape").shape
	assert_near(shape.size.x, 64.0, 0.01, "4 tiles = 64 px wide")
	platform.width_tiles = 6
	assert_near(shape.size.x, 96.0, 0.01, "resizes with width_tiles")
	var other: OneWayPlatform = load("res://scenes/world/platform.tscn").instantiate()
	world.add_child(other)
	assert_near(other.get_node("Shape").shape.size.x, 64.0, 0.01, "each platform has its own shape")


func test_jump_up_through_and_land_on_top() -> void:
	assert_near(player.global_position.y, 0.0, 1.0, "starts on the floor under the platform")
	Input.action_press("jump")
	var highest := 0.0
	for i in 70:
		await step(1)
		highest = minf(highest, player.global_position.y)
	Input.action_release("jump")
	await step(20)
	assert_true(highest < PLATFORM_Y, "passed up through the platform (top y %.1f)" % highest)
	assert_near(player.global_position.y, PLATFORM_Y, 1.0, "landed on top of the platform")
	assert_true(player.is_on_floor(), "standing on it")
	assert_true(player.standing_on_platform(), "knows it stands on a platform")


func test_down_and_jump_drops_through() -> void:
	await _stand_on_platform()
	assert_near(player.global_position.y, PLATFORM_Y, 1.0, "standing on the platform")
	Input.action_press("move_down")
	await step(2)
	Input.action_press("jump")
	await step(2)
	Input.action_release("jump")
	await step(40)
	assert_near(player.global_position.y, 0.0, 1.0, "fell through to the floor below")
	assert_true(player.get_collision_mask_value(6), "platforms collide again afterwards")


func test_plain_down_does_nothing() -> void:
	await _stand_on_platform()
	Input.action_press("move_down")
	await step(30)
	assert_near(player.global_position.y, PLATFORM_Y, 1.0, "still on the platform")
	assert_true(player.machine.is_in(&"Move"), "still in Move")


func test_plain_jump_on_platform_jumps() -> void:
	await _stand_on_platform()
	Input.action_press("jump")
	await step(10)
	assert_true(player.global_position.y < PLATFORM_Y - 10.0, "jumped up off the platform")


func test_down_and_jump_on_solid_ground_is_a_normal_jump() -> void:
	player.global_position = Vector2(200, 0)  # well away from the platform
	await step(5)
	Input.action_press("move_down")
	await step(2)
	Input.action_press("jump")
	var highest := 0.0
	for i in 15:
		await step(1)
		highest = minf(highest, player.global_position.y)
	Input.action_release("jump")
	await step(60)
	assert_true(highest < -20.0, "jumped (top y %.1f)" % highest)
	assert_near(player.global_position.y, 0.0, 1.0, "landed on the floor, didn't fall through it")
	assert_true(player.get_collision_mask_value(6), "platform collision untouched")


func test_enemy_stands_and_walks_on_a_platform() -> void:
	player.global_position = Vector2(-350, 0)  # out of sight
	var skel: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	skel.position = Vector2(0, PLATFORM_Y - 10)
	world.add_child(skel)
	await step(40)
	assert_true(skel.get_collision_mask_value(6), "walking enemies collide with platforms")
	assert_true(skel.is_on_floor(), "skeleton is standing")
	assert_near(skel.global_position.y, PLATFORM_Y, 1.0, "on top of the platform")
	# Its ledge check sees the platform as floor in the middle, and its edge as a ledge.
	skel.global_position.x = 0.0
	skel.velocity.x = 30.0
	assert_true(not skel.keep_off_ledges(), "middle of the platform: keeps walking")
	skel.global_position.x = 28.0
	skel.velocity.x = 30.0
	skel.max_step_down = 20.0  # the floor is 48 px below: too deep a step
	assert_true(skel.keep_off_ledges(), "edge of the platform: stops")


func test_flying_enemy_ignores_platforms() -> void:
	var ghost: Enemy = load("res://scenes/enemies/ghost.tscn").instantiate()
	world.add_child(ghost)
	await step(1)
	assert_true(not ghost.get_collision_mask_value(6), "ghosts float through platforms")
