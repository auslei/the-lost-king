extends TestCase
## Player movement: running, facing, full jump vs short hop, coyote time, jump buffer.
## Each test builds a tiny world: a floor whose top is at y = 0, from x = -400 to x = 0.

const ACTIONS := ["move_left", "move_right", "jump"]

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(400, 32)
	shape.shape = rect
	shape.position = Vector2(-200, 16)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(-200, 0)
	world.add_child(player)
	tree.root.add_child(world)
	await step(10)  # let the player settle on the floor


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	world.queue_free()
	await step(1)


func test_stands_on_floor() -> void:
	assert_true(player.is_on_floor(), "player should be standing on the floor")
	assert_near(player.position.y, 0.0, 1.0, "feet should be at floor height")


func test_runs_right_and_faces_right() -> void:
	Input.action_press("move_right")
	await step(30)
	assert_true(player.position.x > -200.0, "should have moved right")
	assert_near(player.velocity.x, player.run_speed, 1.0, "should reach full run speed")
	assert_true(player.body.scale.x == 1.0, "should face right")


func test_runs_left_and_faces_left() -> void:
	Input.action_press("move_left")
	await step(30)
	assert_true(player.position.x < -200.0, "should have moved left")
	assert_true(player.body.scale.x == -1.0, "should face left (mirrored)")


func test_stops_when_no_input() -> void:
	Input.action_press("move_right")
	await step(20)
	Input.action_release("move_right")
	await step(20)
	assert_near(player.velocity.x, 0.0, 0.01, "should come to a stop")


func _peak_height_of_jump(hold_frames: int) -> float:
	var start_y := player.position.y
	var highest := start_y
	Input.action_press("jump")
	for i in 80:
		if i == hold_frames:
			Input.action_release("jump")
		await step(1)
		highest = minf(highest, player.position.y)
	return start_y - highest


func test_full_jump_reaches_jump_height() -> void:
	var peak := await _peak_height_of_jump(60)
	assert_near(peak, player.jump_height, player.jump_height * 0.1, "held jump should reach jump_height")
	assert_true(player.is_on_floor(), "should land again")



func test_can_still_jump_with_coyote_time_turned_off() -> void:
	player.coyote_time = 0.0
	var peak := await _peak_height_of_jump(60)
	assert_true(peak > player.jump_height * 0.5, "setting coyote_time to 0 must not disable jumping")


func test_short_hop_is_lower_than_full_jump() -> void:
	var peak := await _peak_height_of_jump(4)
	assert_true(peak > 4.0, "a tap should still leave the ground")
	assert_true(peak < player.jump_height * 0.6, "a tap should be a short hop (got %.1f px)" % peak)


func _walk_off_ledge() -> void:
	player.position = Vector2(-10, 0)
	await step(2)
	Input.action_press("move_right")
	while player.is_on_floor():
		await step(1)
	Input.action_release("move_right")


func test_coyote_jump_inside_window_works() -> void:
	await _walk_off_ledge()
	await step(2)  # 2/60 s = 0.033 s after leaving the ledge, inside the 0.1 s window
	Input.action_press("jump")
	await step(2)
	assert_true(player.velocity.y < 0.0, "jump just after leaving a ledge should still work")


func test_coyote_jump_after_window_fails() -> void:
	await _walk_off_ledge()
	await step(12)  # 0.2 s: too late
	Input.action_press("jump")
	await step(2)
	assert_true(player.velocity.y > 0.0, "jump long after leaving a ledge should not happen")


func test_jump_pressed_just_before_landing_is_buffered() -> void:
	player.position = Vector2(-200, -30)
	player.velocity = Vector2.ZERO
	await step(8)  # 0.13 s of falling: coyote time is used up, landing is ~0.07 s away
	assert_true(not player.is_on_floor() and player.position.y < -4.0, "setup: should still be in the air")
	Input.action_press("jump")
	await step(1)
	Input.action_release("jump")
	await step(6)
	assert_true(player.position.y < -10.0, "a jump pressed just before landing should fire on landing")


func test_jump_pressed_long_before_landing_is_ignored() -> void:
	player.position = Vector2(-200, -150)
	player.velocity = Vector2.ZERO
	await step(10)  # coyote time used up; landing is still ~0.26 s away (buffer is 0.12 s)
	Input.action_press("jump")
	await step(1)
	Input.action_release("jump")
	await step(60)
	assert_true(player.is_on_floor(), "should simply land")
	assert_near(player.position.y, 0.0, 1.0, "should not have jumped after landing")
