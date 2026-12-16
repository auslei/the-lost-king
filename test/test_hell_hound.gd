extends TestCase
## Hell Hound: paces, runs at you, then a lunge-jump with a wind-up and a
## recovery pause. Floor top is y = 0 (x -800..800). Player stands at x = -200 facing right.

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


func _hound(x: float) -> Enemy:
	var e: Enemy = load("res://scenes/enemies/hell_hound.tscn").instantiate()
	e.position = Vector2(x, 0)
	world.add_child(e)
	return e


func _wait_for(e: Enemy, state: StringName, max_frames := 120) -> void:
	for i in max_frames:
		if e.machine.is_in(state):
			return
		await step(1)


## The Lunge state's current phase (0 wind-up, 1 leap, 2 recover).
func _phase(e: Enemy) -> int:
	return e.machine.current._phase


func test_hound_paces_and_never_lunges_at_a_far_player() -> void:
	var e := _hound(300)  # 500 px away
	var attacked := [false]
	e.machine.state_changed.connect(func(s): if s == &"Attack": attacked[0] = true)
	await step(150)
	assert_true(e.machine.is_in(&"Patrol"), "far player: keeps pacing")
	assert_true(absf(e.position.x - 300.0) > 1.0, "it walks")
	assert_true(not attacked[0], "no lunge out of range")
	assert_near(player.health.current, 100.0, 0.001, "no damage")


func test_hound_runs_fast_at_a_player_it_sees() -> void:
	var e := _hound(-50)  # 150 px: seen, but too far to lunge yet
	await step(4)
	assert_true(e.machine.is_in(&"Chase"), "spotted the player")
	assert_true(e.sprite.animation == &"run", "runs, not walks")
	await step(6)
	assert_true(e.velocity.x < -e.patrol_speed * 2.0, "much faster than pacing (vx=%.0f)" % e.velocity.x)
	await _wait_for(e, &"Attack")
	assert_true(e.machine.is_in(&"Attack"), "close enough: lunges")


func test_hound_winds_up_before_the_lunge_and_it_hurts() -> void:
	var e := _hound(-120)  # 80 px: in lunge range
	await _wait_for(e, &"Attack")
	assert_true(_phase(e) == 0, "starts with the wind-up")
	assert_true(e.base_color != e.normal_color(), "glows red as a warning")
	await step(int(e.telegraph_time * 60) - 4)
	assert_true(_phase(e) == 0 and e.is_on_floor(), "still crouched on the ground")
	assert_near(player.health.current, 100.0, 0.001, "no damage during the wind-up")
	await step(40)
	assert_near(player.health.current, 100.0 - e.attack_damage, 0.001, "the lunge bites")


func test_hound_lunge_misses_a_player_who_got_away() -> void:
	var e := _hound(-120)
	await _wait_for(e, &"Attack")
	await step(int(e.telegraph_time * 60) + 2)  # just took off
	assert_true(_phase(e) == 1, "in the air")
	player.global_position.x = -500  # well out of its path
	await step(40)
	assert_near(player.health.current, 100.0, 0.001, "nothing in its path: no damage")


func test_hound_pauses_after_landing_and_can_be_punished() -> void:
	var e := _hound(-120)
	await _wait_for(e, &"Attack")
	for i in 90:
		if _phase(e) == 2:
			break
		await step(1)
	assert_true(_phase(e) == 2, "landed: recovering")
	assert_true(e.is_on_floor() and not e.hitbox.is_active(), "on the ground, bite off")
	var hp := e.health.current
	e.hurtbox.receive_hit(make_hit(world, 5.0, e.global_position + Vector2(-10, -10)))
	assert_true(e.health.current < hp, "hit during the recovery")
	assert_true(e.machine.is_in(&"Attack") and _phase(e) == 2, "a light hit doesn't cut the pause short")
	var chased := [false]
	e.machine.state_changed.connect(func(s): if s == &"Chase": chased[0] = true)
	await step(int(e.recover_time * 60) + 4)
	assert_true(chased[0], "pause over: back to chasing")


func test_hound_hops_in_place_rather_than_into_a_pit() -> void:
	var e := _hound(700)  # floor ends at x = 800
	await step(3)
	var lunge = e.machine.get_node("Attack")
	assert_true(lunge._floor_below(e, 750.0), "floor at 750")
	assert_true(not lunge._floor_below(e, 900.0), "pit at 900")
	player.global_position = Vector2(770, 0)
	lunge._leap(e)
	assert_true(e.velocity.x > 0.0, "landing on floor: leaps at the player")
	player.global_position = Vector2(880, 0)
	lunge._leap(e)
	assert_near(e.velocity.x, 0.0, 0.001, "landing in a pit: hops on the spot")


func test_hound_gives_up_on_a_player_who_runs_far() -> void:
	var e := _hound(-50)
	await step(4)
	assert_true(e.machine.is_in(&"Chase"), "chasing")
	player.global_position.x = -500  # 450 px: past lose_range
	await step(3)
	assert_true(e.machine.is_in(&"Patrol"), "lost interest")


func test_hound_dies_drops_ashes_and_is_removed() -> void:
	var e := _hound(300)
	await step(2)
	e.hurtbox.receive_hit(make_hit(world, e.health.max_health, e.global_position + Vector2(-10, -10)))
	assert_true(e.machine.is_in(&"Dead"), "dead")
	assert_true(drops(world).ashes == e.ashes_reward, "drops its Ashes")
	assert_true(e.ashes_reward < 30, "a small reward (less than a skeleton)")
	await step(40)
	assert_true(not is_instance_valid(e), "removed after the death puff")


func test_hound_is_solid() -> void:
	var e := _hound(300)
	await step(2)
	assert_true(e.get_collision_layer_value(3), "blocks the player like a skeleton")


## A wide one-way platform from x = -160 to 160, high above the floor (top y = -150).
func _high_platform() -> void:
	var platform: OneWayPlatform = load("res://scenes/world/platform.tscn").instantiate()
	platform.width_tiles = 20
	platform.position = Vector2(-160, -150)
	world.add_child(platform)


func test_hound_lunges_along_a_platform_but_not_off_it() -> void:
	_high_platform()
	var e := _hound(-40)
	e.position.y = -150
	player.global_position = Vector2(60, -150)
	await step(5)
	var lunge = e.machine.get_node("Attack")
	assert_true(lunge._floor_below(e, 100.0), "the platform counts as floor")
	lunge._leap(e)
	assert_true(e.velocity.x > 0.0, "player on the same platform: leaps at them")
	var start_x := e.global_position.x
	await step(20)
	assert_true(e.global_position.x - start_x > 20.0, "it really moved along (dx=%.0f)" % (e.global_position.x - start_x))
	e.global_position = Vector2(100, -150)  # back on the platform, near its end
	e.velocity = Vector2.ZERO
	player.global_position = Vector2(220, -150)  # in the air past the end (x = 160)
	assert_true(not lunge._floor_below(e, 200.0), "past the end: a drop")
	lunge._leap(e)
	assert_near(e.velocity.x, 0.0, 0.001, "it would land off the platform: hops on the spot")
