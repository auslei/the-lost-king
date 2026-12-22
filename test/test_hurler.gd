extends TestCase
## Rock Hurler: stands its ground, lobs rocks in an arc at a knight it can see, and
## shoves him away when he gets close. It never walks up to him.
## The room: flat floor, top at y = 0 (x -800..800), walls at both ends. Knight at x = 0 facing right.

const HURLER := "res://scenes/enemies/hurler.tscn"
const ACTIONS := ["block", "dodge", "move_left", "move_right"]

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	for rect in [Rect2(-800, 0, 1600, 32), Rect2(-832, -400, 32, 432), Rect2(800, -400, 32, 432)]:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = rect.size
		shape.shape = r
		shape.position = rect.position + rect.size / 2.0
		body.add_child(shape)
		world.add_child(body)
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	tree.root.add_child(world)
	await step(5)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	world.queue_free()
	await step(1)
	clear_audio()


func _hurler(x: float) -> Enemy:
	var e: Enemy = load(HURLER).instantiate()
	e.position = Vector2(x, 0)
	world.add_child(e)
	return e


func _rocks() -> Array:
	return world.get_children().filter(func(c): return c is Rock and not c.is_queued_for_deletion())


func _wait_for(e: Enemy, state: StringName, max_frames := 300) -> void:
	for i in max_frames:
		if e.machine.is_in(state):
			return
		await step(1)


## Waits for the next rock to leave the hurler's hand and returns it (null if none came).
func _next_rock(max_frames := 300) -> Rock:
	for i in max_frames:
		var rocks := _rocks()
		if not rocks.is_empty():
			return rocks[0]
		await step(1)
	return null


## Waits until the knight has lost health, at most `frames`. True if he did.
func _knight_gets_hurt(frames: int) -> bool:
	var before := player.health.current
	for i in frames:
		await step(1)
		if player.health.current < before:
			return true
	return false


func test_a_hurler_is_tougher_than_a_skeleton_and_hard_to_push() -> void:
	var e := _hurler(600)
	var skeleton: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	assert_true(e.health.max_health >= 2.0 * skeleton.get_node("Health").max_health, "much more health than a skeleton (%.0f)" % e.health.max_health)
	skeleton.free()
	await step(5)
	var light := make_hit(world, 5.0, e.global_position + Vector2(-20, -30))
	light.knockback = player.light_knockback
	e.hurtbox.receive_hit(light)
	await step(20)
	assert_near(e.global_position.x, 600.0, 0.5, "a light hit does not move it")
	var heavy := make_hit(world, 5.0, e.global_position + Vector2(-20, -30))
	heavy.knockback = player.heavy_knockback
	e.hurtbox.receive_hit(heavy)
	await step(20)
	assert_true(e.global_position.x > 601.0 and e.global_position.x < 600.0 + player.heavy_knockback, "a heavy hit moves it only a little (x %.1f)" % e.global_position.x)


func test_a_hurler_ignores_a_knight_it_cannot_see() -> void:
	var e := _hurler(500)
	await step(240)
	assert_true(e.machine.is_in(&"Watch"), "too far: it just stands there")
	assert_true(_rocks().is_empty(), "no rocks")
	assert_near(e.global_position.x, 500.0, 0.5, "and it does not come closer")


func test_a_hurler_winds_up_then_throws_then_pauses() -> void:
	var e := _hurler(200)
	await _wait_for(e, &"Throw")
	assert_true(e.machine.is_in(&"Throw"), "seen at a distance: it throws")
	assert_true(e.sprite.animation == &"windup" and e.base_color != e.normal_color(), "first the warning: rock held high, red glow")
	assert_true(e.facing() < 0.0, "facing the knight")
	await step(int(e.telegraph_time * 60) - 4)
	assert_true(_rocks().is_empty(), "no rock during the wind-up")
	await step(8)
	assert_true(_rocks().size() == 1, "then one rock flies (%d)" % _rocks().size())
	assert_true(e.sprite.animation == &"throw" and e.base_color == e.normal_color(), "empty hand out, glow gone")
	await step(int(e.recover_time * 60) - 10)
	assert_true(e.machine.is_in(&"Throw") and _rocks().size() <= 1, "it pauses before the next one")


func test_a_rock_lands_on_a_standing_knight_at_any_range() -> void:
	for x in [90.0, 180.0, 270.0, -150.0]:
		var e := _hurler(x)
		var full := player.health.current
		var rock := await _next_rock()
		assert_true(rock != null, "from %d px it throws" % x)
		assert_true(await _knight_gets_hurt(120), "the rock thrown from %d px lands on him" % x)
		assert_near(player.health.current, full - e.attack_damage, 0.001, "and does the hurler's damage")
		await step(2)
		assert_true(not is_instance_valid(rock), "the rock is spent: it hurts once")
		assert_near(e.global_position.x, x, 0.5, "the hurler at %d px never moved" % x)
		e.free()
		player.global_position = Vector2.ZERO
		player.velocity = Vector2.ZERO
		await step(40)


func test_a_rock_flies_in_an_arc() -> void:
	_hurler(200)
	var rock := await _next_rock()
	var start := rock.global_position.y
	var top := start
	while is_instance_valid(rock):
		top = minf(top, rock.global_position.y)
		await step(1)
	assert_true(top < start - 20.0, "it rose above the hand before coming down (start %.0f, top %.0f)" % [start, top])


func test_a_rock_misses_a_knight_who_moved_and_breaks_on_the_ground() -> void:
	_hurler(200)
	var rock := await _next_rock()
	player.global_position = Vector2(-120, 0)  # he walked on after it left the hand
	var last := Vector2.ZERO
	for i in 180:
		if not is_instance_valid(rock):
			break
		last = rock.global_position
		await step(1)
	assert_true(not is_instance_valid(rock), "the rock broke")
	assert_true(absf(last.x) < 20.0 and last.y > -30.0, "on the ground where he had stood (%s)" % last)
	assert_near(player.health.current, player.health.max_health, 0.001, "and did not hurt him")


func test_a_rock_passes_through_a_rolling_knight() -> void:
	_hurler(200)
	var rock := await _next_rock()
	player.hurtbox.invincible = true  # as if mid-roll when it arrives
	for i in 180:
		if not is_instance_valid(rock):
			break
		await step(1)
	assert_true(not is_instance_valid(rock), "the rock went on into the ground")
	assert_near(player.health.current, player.health.max_health, 0.001, "the roll saved him")


func test_a_rock_breaks_on_a_wall() -> void:
	var rock: Rock = load("res://scenes/enemies/rock.tscn").instantiate()
	rock.setup(Vector2(760, -100), Vector2(200, -50), 10.0)
	world.add_child(rock)
	var last := Vector2.ZERO
	for i in 120:
		if not is_instance_valid(rock):
			break
		last = rock.global_position
		await step(1)
	assert_true(not is_instance_valid(rock), "gone")
	assert_true(last.x > 780.0 and last.y < -40.0, "it broke on the wall, not the floor (%s)" % last)


func test_a_blocked_rock_only_chips() -> void:
	var e := _hurler(200)
	await step(5)
	Input.action_press("block")
	var full := player.health.current
	var hurt := await _knight_gets_hurt(300)
	Input.action_release("block")
	assert_true(hurt, "a block lets a little through")
	assert_near(player.health.current, full - e.attack_damage * player.block_damage_taken, 0.001, "only the chip damage")
	assert_true(not player.machine.is_in(&"Hurt"), "and he is not staggered")


func test_a_hurler_shoves_a_knight_who_comes_close() -> void:
	var e := _hurler(40)
	var shove: Node = e.machine.get_node("Shove")
	await _wait_for(e, &"Shove", 30)
	assert_true(e.machine.is_in(&"Shove"), "close: it shoves instead of throwing")
	assert_true(e.sprite.animation == &"shove_windup" and e.base_color != e.normal_color(), "with a visible wind-up")
	await step(int(shove.windup_time * 60) - 4)
	assert_near(player.health.current, player.health.max_health, 0.001, "no damage during the wind-up")
	assert_true(await _knight_gets_hurt(30), "then the shove lands")
	assert_near(player.health.current, player.health.max_health - shove.damage, 0.001, "for a little damage")
	assert_true(shove.damage < e.attack_damage, "less than a rock")
	assert_true(player.velocity.x < -player.knockback_speed * 1.5, "and throws him back hard (vx %.0f)" % player.velocity.x)
	await step(50)
	assert_true(player.global_position.x < -60.0, "he lands well away (x %.0f)" % player.global_position.x)
	assert_true(_rocks().is_empty(), "no rock was thrown up close")
	assert_near(e.global_position.x, 40.0, 0.5, "the hurler stayed put")


func test_a_blocked_shove_does_not_throw_the_knight() -> void:
	var e := _hurler(40)
	var shove: Node = e.machine.get_node("Shove")
	Input.action_press("block")
	await step(12)  # past the parry window: a plain block
	var hurt := await _knight_gets_hurt(120)
	var vx := player.velocity.x
	Input.action_release("block")
	assert_true(hurt, "a block lets a little through")
	assert_near(player.health.current, player.health.max_health - shove.damage * player.block_damage_taken, 0.001, "only the chip damage")
	assert_true(absf(vx) < player.knockback_speed, "and he keeps his feet (vx %.0f)" % vx)
	assert_true(e.machine.is_in(&"Shove"), "the hurler carries on")


func test_a_parried_shove_staggers_the_hurler() -> void:
	var e := _hurler(40)
	var shove: Node = e.machine.get_node("Shove")
	await _wait_for(e, &"Shove", 30)
	await step(int(shove.windup_time * 60) - 5)
	Input.action_press("block")  # a fresh press just before the hit = a parry
	await _wait_for(e, &"Stagger", 30)
	Input.action_release("block")
	assert_true(e.machine.is_in(&"Stagger"), "parried: it is staggered")
	assert_true(e.sprite.animation == &"stunned", "and shows its hurt picture (%s)" % e.sprite.animation)
	assert_near(player.health.current, player.health.max_health, 0.001, "no damage")
	await step(int(e.stagger_time * 60) + 5)
	assert_true(not e.machine.is_in(&"Stagger"), "it recovers on its own")


func test_a_hurler_dies_and_pays_ashes() -> void:
	var e := _hurler(600)
	await step(5)
	e.hurtbox.receive_hit(make_hit(world, 999.0, e.global_position + Vector2(-20, -30)))
	await step(2)
	assert_true(e.machine.is_in(&"Dead"), "dead")
	assert_true(drops(world)["ashes"] >= e.ashes_reward, "it dropped its ashes (%s)" % [drops(world)])
	await step(60)
	assert_true(not is_instance_valid(e), "and is gone after the puff")
