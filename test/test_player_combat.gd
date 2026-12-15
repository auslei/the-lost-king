extends TestCase
## Player attacks against a training dummy, and the player getting hit.
## Floor top is y = 0. Player stands at x = -200 facing right.

const ACTIONS := ["move_left", "move_right", "jump", "attack_light", "attack_heavy"]

var world: Node2D
var player: Player
var dummy: TrainingDummy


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


func _add_dummy(x: float, attacks := false) -> void:
	dummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(x, 0)
	dummy.attacks = attacks
	world.add_child(dummy)
	await step(2)


## Tap a button. Waits 2 steps: `physics_frame` fires just BEFORE nodes run their
## physics code, so the player only sees the press during the second step.
func _press(action: String) -> void:
	Input.action_press(action)
	await step(2)
	Input.action_release(action)


func test_light_attack_hits_dummy_in_reach() -> void:
	await _add_dummy(-170)
	await _press("attack_light")
	assert_true(player.machine.is_in(&"Attack"), "should be attacking")
	assert_near(player.stamina.current, 100.0 - player.light_stamina, 0.5, "light attack spends stamina")
	await step(40)
	assert_near(dummy.health.max_health - dummy.health.current, player.light_damage, 0.001,
		"exactly one light hit should land")
	assert_true(player.machine.is_in(&"Move"), "back to Move after the swing")


func test_attack_misses_dummy_out_of_reach() -> void:
	await _add_dummy(-100)  # 100 px away; the lance reaches about 46 px
	await _press("attack_light")
	await step(40)
	assert_near(dummy.health.current, dummy.health.max_health, 0.001, "out of reach: no damage")


func test_attack_behind_misses() -> void:
	await _add_dummy(-230)  # behind the player, who faces right
	await _press("attack_light")
	await step(40)
	assert_near(dummy.health.current, dummy.health.max_health, 0.001, "lance only hits in front")


func test_heavy_attack_costs_and_deals_more() -> void:
	await _add_dummy(-170)
	await _press("attack_heavy")
	assert_near(player.stamina.current, 100.0 - player.heavy_stamina, 0.5, "heavy spends more stamina")
	await step(70)
	assert_near(dummy.health.max_health - dummy.health.current, player.heavy_damage, 0.001,
		"one heavy hit should land")


func test_no_attack_when_stamina_empty() -> void:
	await _add_dummy(-170)
	player.stamina.try_spend(1000.0)
	await _press("attack_light")
	assert_true(player.machine.is_in(&"Move"), "empty stamina: attack refused")
	await step(30)
	assert_near(dummy.health.current, dummy.health.max_health, 0.001, "no damage")


func test_cannot_run_while_attacking() -> void:
	await _press("attack_light")
	Input.action_press("move_right")
	await step(10)
	assert_true(player.machine.is_in(&"Attack"), "still in the swing")
	assert_true(absf(player.velocity.x) < 1.0, "holding right does not move during a light attack")


func test_attacking_dummy_hurts_player_and_knocks_back() -> void:
	dummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(-170, 0)
	dummy.attacks = true
	dummy.attack_interval = 0.3
	dummy.facing = -1  # facing the player
	world.add_child(dummy)
	await step(25)
	assert_near(player.health.current, 100.0 - dummy.attack_damage, 0.001, "dummy's swing should land once")
	assert_true(player.machine.is_in(&"Hurt"), "player staggers")
	assert_true(player.velocity.x < 0.0, "knocked back away from the dummy (to the left)")


func test_player_dies_at_zero_health() -> void:
	var died := [false]
	player.died.connect(func(): died[0] = true)
	player.health.take_damage(95.0)
	player.hurtbox.receive_hit(make_hit(world, 10.0, Vector2(-150, 0)))
	await step(1)
	assert_true(player.machine.is_in(&"Dead"), "player should be dead")
	assert_true(died[0], "died signal should fire")
	assert_true(not player.hurtbox.receive_hit(make_hit(world, 10.0, Vector2.ZERO)), "the dead can't be hit again")


func test_dead_player_ignores_input() -> void:
	player.hurtbox.receive_hit(make_hit(world, 1000.0, Vector2(-150, 0)))
	var x := player.position.x
	Input.action_press("move_right")
	await step(20)
	assert_near(player.position.x, x, 1.0, "no running when dead")


func test_dummy_health_resets_after_a_pause() -> void:
	await _add_dummy(-170)
	dummy.hurtbox.receive_hit(make_hit(world, 50.0, Vector2.ZERO))
	await step(30)
	assert_true(dummy.health.current < dummy.health.max_health, "still damaged shortly after")
	await step(int(dummy.reset_after * 60))
	assert_near(dummy.health.current, dummy.health.max_health, 0.001, "refills after reset_after seconds")


func test_dummy_colour_recovers_after_rapid_hits() -> void:
	await _add_dummy(-170)
	dummy.hurtbox.receive_hit(make_hit(world, 1.0, Vector2.ZERO))
	await step(2)
	dummy.hurtbox.receive_hit(make_hit(world, 1.0, Vector2.ZERO))  # second hit mid-flash
	await step(20)
	assert_true(dummy.sprite.modulate.is_equal_approx(TrainingDummy.BASE_COLOR), "flash should fade back to normal")


func test_dummy_flash_during_warning_returns_to_normal_after_swing() -> void:
	dummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(100, 0)  # far from the player
	dummy.attacks = true
	dummy.attack_interval = 0.5
	dummy.telegraph_time = 0.3
	world.add_child(dummy)
	await step(20)  # warning showing
	dummy.hurtbox.receive_hit(make_hit(world, 1.0, Vector2.ZERO))
	await step(3)
	assert_true(not dummy.sprite.modulate.is_equal_approx(TrainingDummy.BASE_COLOR), "still flashing/warning")
	await step(15)  # swing has happened
	assert_true(dummy.sprite.modulate.is_equal_approx(TrainingDummy.BASE_COLOR), "normal colour after the swing")
