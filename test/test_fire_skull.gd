extends TestCase
## Fire Skull: hovers, flares, swoops at you, drifts back up.
## Floor top is y = 0. Player stands at x = -200 facing right.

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


## A skull already floating at its swoop spot (90 px right of the player, 72 px up).
func _skull(pos := Vector2(-110, -72)) -> Enemy:
	var e: Enemy = load("res://scenes/enemies/fire_skull.tscn").instantiate()
	e.position = pos
	world.add_child(e)
	return e


func _wait_for(e: Enemy, state: StringName, max_frames := 180) -> void:
	for i in max_frames:
		if not is_instance_valid(e) or e.machine.is_in(state):
			return
		await step(1)


func _wait_until_diving(e: Enemy, max_frames := 180) -> void:
	for i in max_frames:
		if e.hitbox.is_active():
			return
		await step(1)


func _swoop(e: Enemy) -> State:
	return e.machine.get_node("Swoop")


func test_skull_stays_home_when_player_is_far() -> void:
	var e := _skull(Vector2(400, -72))
	await step(150)
	assert_true(e.machine.is_in(&"Hover"), "player 600 px away: no swoop")
	assert_true(e.global_position.distance_to(Vector2(400, -72)) < 6.0, "floats where it was placed")


func test_skull_flares_before_the_swoop() -> void:
	var e := _skull()
	await _wait_for(e, &"Swoop")
	assert_true(e.machine.is_in(&"Swoop"), "sees the player and starts a swoop")
	await step(2)
	assert_true(e.sprite.modulate.r > 1.5, "flare: it glows")
	assert_true(not e.hitbox.is_active(), "flare: no hitbox yet")
	await step(int(_swoop(e).flare_time * 60) - 6)
	assert_near(player.health.current, 100.0, 0.001, "no damage during the flare")
	assert_true(not e.hitbox.is_active(), "still flaring just before the dive")
	await step(8)
	assert_true(e.hitbox.is_active(), "dive started after the flare")


func test_swoop_hurts_unblocking_player() -> void:
	var e := _skull()
	await _wait_until_diving(e)
	await step(40)
	assert_near(player.health.current, 100.0 - _swoop(e).swoop_damage, 0.001, "the swoop lands full damage")
	assert_true(not e.machine.is_in(&"Swoop"), "one hit ends the swoop")


func test_blocked_swoop_only_chips_and_stops() -> void:
	Input.action_press("block")
	await step(15)  # holding: past the parry window
	var e := _skull()
	await _wait_until_diving(e)
	await step(40)
	assert_near(player.health.current, 100.0 - _swoop(e).swoop_damage * player.block_damage_taken, 0.001, "blocked: chip damage only")
	assert_true(e.machine.is_in(&"Hover"), "the shield stops the swoop: it flies back up")


func test_parry_knocks_skull_down_and_riposte_crits() -> void:
	var e := _skull()
	await _wait_until_diving(e)
	for i in 60:  # press block just before it reaches the player
		if e.global_position.distance_to(player.global_position + Vector2(0, -20)) < 45.0:
			break
		await step(1)
	Input.action_press("block")
	await step(12)
	assert_near(player.health.current, 100.0, 0.001, "parried: no damage")
	assert_true(e.machine.is_in(&"Stagger"), "parry stuns it")
	assert_true(e.sprite.animation == &"stunned", "its flames go out")
	Input.action_release("block")
	await step(40)
	assert_true(e.is_on_floor(), "knocked down to the ground")
	assert_true(e.machine.is_in(&"Stagger"), "still stunned on the ground")
	var hp := e.health.current
	e.hurtbox.receive_hit(make_hit(world, 5.0, player.global_position))
	assert_near(e.health.current, hp - 5.0 * e.critical_multiplier, 0.001, "a hit while knocked down is a critical")
	assert_true(e.machine.is_in(&"Hover"), "the riposte ends the stun: it floats back up")


func test_skull_returns_to_hover_height_after_swoop() -> void:
	var e := _skull()
	var hover: State = e.machine.get_node("Hover")
	await _wait_until_diving(e)
	await _wait_for(e, &"Hover")
	var low := e.global_position.y
	assert_true(low > -72.0 + 20.0, "it dived down toward the player")
	var reached := false
	for i in 180:
		if absf(e.global_position.y - (player.global_position.y - hover.hover_height)) <= hover.ready_margin:
			reached = true
			break
		await step(1)
	assert_true(reached, "drifts back up to hover height")


func test_missed_swoop_stops_at_the_floor() -> void:
	var e := _skull()
	await _wait_until_diving(e)
	player.global_position = Vector2(500, 0)  # gone from where it aimed
	await _wait_for(e, &"Hover", 60)
	assert_true(e.machine.is_in(&"Hover"), "dive ends at the floor, back to hovering")
	assert_true(e.global_position.y <= 0.0, "didn't go through the floor")
	assert_near(player.health.current, 100.0, 0.001, "missed: no damage")


func test_skull_can_be_killed_and_drops_ashes() -> void:
	var e := _skull(Vector2(400, -72))
	await step(2)
	var died := [false]
	e.died.connect(func(): died[0] = true)
	e.hurtbox.receive_hit(make_hit(world, 5.0, Vector2(390, -72)))
	assert_true(not e.machine.is_in(&"Dead") and drops(world).ashes == 0, "a small hit doesn't kill it or drop anything")
	e.hurtbox.receive_hit(make_hit(world, 1000.0, Vector2(390, -72)))
	assert_true(e.machine.is_in(&"Dead") and died[0], "dead")
	assert_true(drops(world).ashes == e.ashes_reward, "drops its Ashes")
	await step(40)
	assert_true(not is_instance_valid(e), "removed after the death puff")


func test_knocked_down_skull_lands_on_a_platform() -> void:
	var platform: OneWayPlatform = load("res://scenes/world/platform.tscn").instantiate()
	platform.position = Vector2(268, -48)  # x 268..332, top y = -48
	world.add_child(platform)
	var e := _skull(Vector2(300, -100))
	await step(3)
	assert_true(not e.get_collision_mask_value(6), "flying: ignores platforms")
	e.machine.change_to(&"Stagger")
	await step(40)
	assert_true(e.is_on_floor(), "landed")
	assert_true(e.global_position.y < -40.0, "on the platform (top y = -48), not the floor below it (y=%.0f)" % e.global_position.y)
	await step(int(e.stagger_time * 60))
	assert_true(not e.machine.is_in(&"Stagger"), "stun over")
	assert_true(not e.get_collision_mask_value(6), "flying again: platforms ignored again")


func test_knocked_down_skull_over_a_pit_stops_falling() -> void:
	var e := _skull(Vector2(1000, -72))  # the floor ends at x = 800: a pit below
	await step(3)
	e.machine.change_to(&"Stagger")
	var max_fall: float = e.machine.get_node("Stagger").max_fall
	await step(60)
	assert_true(e.machine.is_in(&"Stagger"), "still stunned")
	assert_near(e.global_position.y, -72.0 + max_fall, 1.0, "stopped max_fall px down")
	await step(30)
	assert_near(e.global_position.y, -72.0 + max_fall, 1.0, "hovers there, doesn't drop into the pit")
	assert_true(e.health.current > 0.0, "alive")
