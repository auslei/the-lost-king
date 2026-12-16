extends TestCase
## Ladders (scenes/world/ladder.tscn) and the player's Climb state.
## World: a solid floor with its top at y = 0; a 4-tile one-way platform from
## x = -32 to 32 with its top at y = -96; a 6-tile ladder at x = 0 from the
## platform's top (y = -96) down to the floor (y = 0).

const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "jump", "dodge"]
const TOP := -96.0

var world: Node2D
var player: Player
var ladder: Ladder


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
	var platform: OneWayPlatform = load("res://scenes/world/platform.tscn").instantiate()
	platform.position = Vector2(-32, TOP)
	world.add_child(platform)
	ladder = load("res://scenes/world/ladder.tscn").instantiate()
	ladder.position = Vector2(0, TOP)
	world.add_child(ladder)
	player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(4, 0)  # at the ladder's foot, a little off its middle
	world.add_child(player)
	tree.root.add_child(world)
	await step(10)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	world.queue_free()
	await step(1)


func _grab_from_bottom() -> void:
	Input.action_press("move_up")
	await step(2)


func test_ladder_shape_follows_height() -> void:
	var shape: RectangleShape2D = ladder.get_node("Shape").shape
	assert_near(shape.size.y, 96.0, 0.01, "6 tiles tall")
	assert_near(ladder.bottom(), 0.0, 0.01, "foot at the floor")
	ladder.height_tiles = 3
	assert_near(shape.size.y, 48.0, 0.01, "resizes with height_tiles")


func test_up_at_the_bottom_grabs_and_climbs() -> void:
	await _grab_from_bottom()
	assert_true(player.machine.is_in(&"Climb"), "grabbed the ladder")
	assert_near(player.global_position.x, 0.0, 0.01, "snapped to the ladder's middle")
	await step(20)
	assert_true(player.global_position.y < -10.0, "climbing up (y %.1f)" % player.global_position.y)
	Input.action_release("move_up")
	var y := player.global_position.y
	await step(20)
	assert_near(player.global_position.y, y, 0.01, "no input: hangs still, no gravity")
	assert_true(player.machine.is_in(&"Climb"), "still on the ladder")


func test_climb_animation_steps_per_rung_not_by_time() -> void:
	await _grab_from_bottom()
	assert_true(player.sprite.animation == &"climb", "climbing art, seen from behind")
	var facing := player.facing()
	var start := player.sprite.frame
	await step(20)  # about 23 px climbed: a couple of rungs
	assert_true(player.sprite.frame != start, "hands move while climbing")
	assert_true(player.facing() == facing, "no more mirroring the body to fake it")
	Input.action_release("move_up")
	var held := player.sprite.frame
	await step(20)
	assert_true(player.sprite.frame == held, "hanging still: the pose holds")


func test_left_right_ignored_while_climbing() -> void:
	await _grab_from_bottom()
	Input.action_press("move_right")
	await step(20)
	assert_near(player.global_position.x, 0.0, 0.01, "stays on the ladder")


func test_climbing_to_the_top_steps_off_onto_the_platform() -> void:
	await _grab_from_bottom()
	await step(120)  # 96 px at 70 px/s
	assert_true(player.machine.is_in(&"Move"), "stepped off at the top")
	Input.action_release("move_up")
	await step(20)
	assert_near(player.global_position.y, TOP, 1.0, "standing on the top platform")
	assert_true(player.is_on_floor(), "on the floor up there")
	assert_true(player.get_collision_mask_value(6), "platforms collide again")


func test_holding_up_at_the_top_doesnt_grab_again() -> void:
	player.global_position = Vector2(0, TOP)
	await step(10)
	Input.action_press("move_up")
	await step(10)
	assert_true(player.machine.is_in(&"Move"), "already at the top: Up does nothing")
	assert_near(player.global_position.y, TOP, 1.0, "still on the platform")


func test_down_at_the_top_grabs_and_climbs_down_to_the_ground() -> void:
	player.global_position = Vector2(2, TOP)
	await step(10)
	assert_near(player.global_position.y, TOP, 1.0, "standing on the ladder's top")
	Input.action_press("move_down")
	await step(2)
	assert_true(player.machine.is_in(&"Climb"), "Down on the top grabs the ladder")
	await step(20)
	assert_true(player.global_position.y > TOP + 5.0, "climbing down through the platform")
	await step(120)
	assert_true(player.machine.is_in(&"Move"), "back in Move on the ground")
	assert_near(player.global_position.y, 0.0, 1.0, "standing on the floor")


func test_down_at_the_bottom_does_nothing() -> void:
	Input.action_press("move_down")
	await step(10)
	assert_true(player.machine.is_in(&"Move"), "Down only grabs from the top")


func test_jump_lets_go() -> void:
	await _grab_from_bottom()
	await step(30)
	Input.action_release("move_up")
	Input.action_press("jump")
	await step(2)
	assert_true(player.machine.is_in(&"Move"), "let go")
	assert_true(player.velocity.y < 0.0, "a small hop up")
	Input.action_release("jump")
	await step(90)
	assert_near(player.global_position.y, 0.0, 1.0, "fell back to the floor")
	assert_true(player.machine.is_in(&"Move"), "free again")


func test_getting_hit_knocks_you_off() -> void:
	await _grab_from_bottom()
	await step(20)
	var hit := make_hit(world, 10.0, player.global_position + Vector2(20, -20))
	player.hurtbox.receive_hit(hit)
	assert_true(player.machine.is_in(&"Hurt"), "knocked off the ladder")
	assert_true(player.get_collision_mask_value(6), "platform collision back on")
	Input.action_release("move_up")
	await step(60)
	assert_true(player.global_position.y > -1.0, "fell to the floor (y %.1f)" % player.global_position.y)


func test_cant_grab_while_rolling() -> void:
	player.machine.change_to(&"Roll")
	Input.action_press("move_up")
	await step(5)
	assert_true(player.machine.is_in(&"Roll"), "mid-roll: no grab")
	await step(40)  # the roll ends (it carried us off the ladder); Up still held
	player.global_position.x = 0.0  # back at the ladder
	await step(3)
	assert_true(player.machine.is_in(&"Climb"), "after the roll, Up grabs")


func test_up_away_from_a_ladder_does_nothing() -> void:
	player.global_position = Vector2(100, 0)
	await step(5)
	Input.action_press("move_up")
	await step(10)
	assert_true(player.machine.is_in(&"Move"), "no ladder: stays in Move")
	assert_near(player.global_position.y, 0.0, 1.0, "still on the floor")


func test_no_attacks_while_climbing() -> void:
	await _grab_from_bottom()
	Input.action_press("attack_light")
	await step(3)
	Input.action_release("attack_light")
	assert_true(player.machine.is_in(&"Climb"), "attack ignored on the ladder")
