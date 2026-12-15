extends TestCase
## "Roll sometimes doesn't work": a press during another action must not be lost.
## Each test presses dodge in a tricky moment and checks a roll follows soon after.

const ACTIONS := ["move_left", "move_right", "jump", "attack_light", "attack_heavy", "dodge", "block"]

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1600, 32)
	shape.shape = rect
	shape.position = Vector2(0, 16)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(-200, 0)
	world.add_child(player)
	tree.root.add_child(world)
	await step(5)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	world.queue_free()
	await step(1)


func _tap(action: String) -> void:
	Input.action_press(action)
	await step(2)
	Input.action_release(action)


func _rolled_within(frames: int) -> bool:
	for i in frames:
		if player.machine.is_in(&"Roll"):
			return true
		await step(1)
	return false


func test_roll_pressed_near_end_of_attack_happens() -> void:
	await _tap("attack_light")
	await step(18)  # late in the swing (attack lasts ~25 frames)
	await _tap("dodge")
	assert_true(await _rolled_within(20), "roll pressed during attack recovery should come out")


func test_roll_pressed_just_before_landing_happens() -> void:
	player.position = Vector2(-200, -40)
	await step(12)  # falling, about to land
	await _tap("dodge")
	assert_true(await _rolled_within(20), "roll pressed just before landing should come out")


func test_roll_pressed_at_end_of_hurt_happens() -> void:
	player.hurtbox.receive_hit(make_hit(world, 5.0, Vector2(-180, -20)))
	await step(int(player.hurt_time * 60) - 6)
	await _tap("dodge")
	assert_true(await _rolled_within(20), "roll pressed at the end of a stagger should come out")


func test_old_roll_press_does_not_fire_later() -> void:
	await _tap("attack_heavy")  # long swing (~42 frames)
	await step(2)
	await _tap("dodge")  # pressed right at the start: too early to keep
	await step(60)
	assert_true(not player.machine.is_in(&"Roll"), "a press from long ago must not fire a surprise roll")


func test_roll_while_holding_shift_and_direction() -> void:
	Input.action_press("move_right")
	await step(5)
	await _tap("dodge")
	assert_true(await _rolled_within(3), "roll while running")
