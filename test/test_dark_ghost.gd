extends TestCase
## Dark Ghost: vanishes (can't be hit), reappears next to you, shrieks.
## Floor top is y = 0. Player stands at x = -200 facing right.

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
	world.queue_free()
	await step(1)


func _ghost(pos: Vector2) -> Enemy:
	var e: Enemy = load("res://scenes/enemies/dark_ghost.tscn").instantiate()
	e.position = pos
	world.add_child(e)
	return e


func _wall(x: float) -> void:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 200)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(x, -100)
	world.add_child(wall)


func _wait_for(e: Enemy, state: StringName, max_frames := 180) -> void:
	for i in max_frames:
		if e.machine.is_in(state):
			return
		await step(1)


func test_ghost_stays_idle_when_player_is_far() -> void:
	var e := _ghost(Vector2(400, -28))
	await step(150)
	assert_true(e.machine.is_in(&"Idle"), "player 600 px away: doesn't vanish")


func test_ghost_vanishes_when_it_sees_the_player() -> void:
	var e := _ghost(Vector2(-120, -28))
	await _wait_for(e, &"Blink")
	assert_true(e.machine.is_in(&"Blink"), "player near: vanishes after its idle time")


func test_ghost_can_be_hit_only_while_visible() -> void:
	var e := _ghost(Vector2(-120, -28))
	await step(2)
	var full := e.health.current
	assert_true(e.hurtbox.receive_hit(make_hit(world, 5.0, Vector2(-130, -28))), "visible: the hit lands")
	assert_near(e.health.current, full - 5.0, 0.001, "visible: loses health")
	e.machine.change_to(&"Blink")
	await step(50)  # fully vanished
	assert_true(not e.sprite.visible, "hidden")
	assert_true(not e.hurtbox.receive_hit(make_hit(world, 5.0, Vector2(-130, -28))), "hidden: the hit passes through")
	assert_near(e.health.current, full - 5.0, 0.001, "hidden: no health lost")


func test_ghost_reappears_next_to_the_player() -> void:
	var e := _ghost(Vector2(100, -28))
	var blink: State = e.machine.get_node("Blink")
	e.machine.change_to(&"Blink")
	await _wait_for(e, &"Shriek")
	assert_true(e.machine.is_in(&"Shriek"), "reappeared and shrieks")
	var dx := absf(e.global_position.x - player.global_position.x)
	assert_near(dx, blink.appear_distance, 2.0, "reappears appear_distance px from the player")
	var ghost_box: Rect2 = e.hurtbox.get_node("Shape").shape.get_rect()
	ghost_box.position += e.hurtbox.global_position
	var player_box: Rect2 = player.hurtbox.get_node("Shape").shape.get_rect()
	player_box.position += player.hurtbox.get_node("Shape").global_position
	assert_true(not ghost_box.intersects(player_box), "never inside the player")


func test_ghost_reappears_away_from_walls() -> void:
	var e := _ghost(Vector2(100, -28))
	await step(2)
	var blink: State = e.machine.get_node("Blink")
	seed(7)
	var sides := {}
	for i in 20:
		sides[signf(blink.appear_spot(e).x - player.global_position.x)] = true
	assert_true(sides.has(1.0) and sides.has(-1.0), "open space: either side")
	_wall(-170)  # a wall just right of the player
	await step(2)
	var all_left := true
	for i in 20:
		all_left = all_left and blink.appear_spot(e).x < player.global_position.x
	assert_true(all_left, "wall on the right: always appears on the left")


func test_shriek_telegraphs_then_hurts_player_in_range() -> void:
	var e := _ghost(Vector2(-152, -28))  # 48 px away: in blast range
	var shriek: State = e.machine.get_node("Shriek")
	await step(2)
	e.machine.change_to(&"Shriek")
	await step(2)
	assert_true(e.sprite.animation == &"shriek", "wind-up: shriek animation")
	await step(int(shriek.telegraph_time * 60) - 6)
	assert_near(player.health.current, 100.0, 0.001, "no damage during the wind-up")
	assert_true(not e.hitbox.is_active(), "no blast yet")
	await step(10)
	assert_near(player.health.current, 100.0 - shriek.blast_damage, 0.001, "the blast lands after the wind-up")


func test_shriek_misses_player_out_of_range() -> void:
	var e := _ghost(Vector2(-100, -28))  # 100 px away: out of blast range
	await step(2)
	e.machine.change_to(&"Shriek")
	await step(60)
	assert_true(e.machine.is_in(&"Idle"), "blast over")
	assert_near(player.health.current, 100.0, 0.001, "out of range: no damage")


func test_ghost_can_be_killed_and_drops_ashes() -> void:
	var e := _ghost(Vector2(400, -28))
	await step(2)
	var died := [false]
	e.died.connect(func(): died[0] = true)
	e.hurtbox.receive_hit(make_hit(world, 5.0, Vector2(390, -28)))
	assert_true(not e.machine.is_in(&"Dead") and drops(world).ashes == 0, "a small hit doesn't kill it or drop anything")
	e.hurtbox.receive_hit(make_hit(world, 1000.0, Vector2(390, -28)))
	assert_true(e.machine.is_in(&"Dead") and died[0], "dead")
	assert_true(drops(world).ashes == e.ashes_reward, "drops its Ashes")
	await step(40)
	assert_true(not is_instance_valid(e), "removed after the death puff")
