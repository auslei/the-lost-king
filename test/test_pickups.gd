extends TestCase
## Kill rewards fall on the ground as pickups; walk into them to collect.
## Floor top is y = 0 from x = -400 to 400; nothing (a pit) beyond.

var world: Node2D
var player: Player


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
	player.position = Vector2(-300, 0)
	world.add_child(player)
	tree.root.add_child(world)
	await step(5)


func after_each() -> void:
	world.queue_free()
	await step(1)


func _pickup(at: Vector2, kind := Pickup.Kind.ASHES, amount := 30) -> Pickup:
	return Pickup.spawn(world, at, kind, amount)


func test_drop_falls_to_the_floor() -> void:
	var p := _pickup(Vector2(100, -80))  # e.g. a ghost killed in the air
	assert_true(p != null, "there's a floor below: it drops")
	await step(60)
	assert_near(p.position.y, 0.0, 0.01, "landed on the floor")


func test_walking_in_collects_and_saves() -> void:
	var p := _pickup(Vector2(100, 0))
	await step(2)
	assert_true(GameState.ashes == 0, "not yours until picked up")
	player.global_position = Vector2(100, 0)
	await step(3)
	assert_true(GameState.ashes == 30, "picked up")
	assert_true(not is_instance_valid(p) or p.is_queued_for_deletion(), "gone from the ground")
	GameState.reset()
	GameState.load_game()
	assert_true(GameState.ashes == 30, "saved on pickup")


func test_shards_go_to_the_right_pocket() -> void:
	_pickup(Vector2(100, 0), Pickup.Kind.SHARD, 1)
	_pickup(Vector2(110, 0), Pickup.Kind.RARE_SHARD, 2)
	await step(2)
	player.global_position = Vector2(105, 0)
	await step(3)
	assert_true(GameState.shards == 1 and GameState.rare_shards == 2 and GameState.ashes == 0, "1 shard, 2 rare")


func test_a_dead_player_does_not_collect() -> void:
	_pickup(Vector2(100, 0))
	player.hurtbox.receive_hit(make_hit(world, 100000.0, player.global_position + Vector2(10, -20)))
	await step(2)
	player.global_position = Vector2(100, 0)
	await step(3)
	assert_true(drops(world).ashes == 30, "still on the ground")


func test_no_floor_below_pays_at_once() -> void:
	var p := _pickup(Vector2(600, -20))  # over the pit
	assert_true(p == null, "nothing to land on: no pickup")
	assert_true(GameState.ashes == 30, "paid straight away")


func test_uncollected_drops_are_not_saved() -> void:
	_pickup(Vector2(100, 0))
	GameState.save()
	GameState.reset()
	GameState.load_game()
	assert_true(GameState.ashes == 0, "left on the ground = lost on reload")


func test_killed_enemy_drops_where_it_died() -> void:
	var e: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	e.position = Vector2(150, 0)
	e.sapphire_chance = 0.0  # no lucky extra drop
	world.add_child(e)
	await step(2)
	var spot := e.global_position
	e.hurtbox.receive_hit(make_hit(world, 100000.0, spot + Vector2(-10, -20)))
	var found: Array = world.get_children().filter(func(c): return c is Pickup)
	assert_true(found.size() == 1, "one pickup (%d)" % found.size())
	assert_true(found.size() == 1 and absf(found[0].position.x - spot.x) < 1.0, "lying where it died")
	assert_true(GameState.ashes == 0, "not paid until picked up")


func test_spread_into_a_wall_drops_under_the_body() -> void:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(32, 64)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(216, -32)  # left face at x = 200
	world.add_child(wall)
	await step(2)
	var p := Pickup.spawn(world, Vector2(190, 0), Pickup.Kind.SHARD, 1, 20.0)
	assert_near(p.global_position.x, 190.0, 0.01, "not pushed into the wall")
	var q := Pickup.spawn(world, Vector2(100, 0), Pickup.Kind.SHARD, 1, -20.0)
	assert_near(q.global_position.x, 80.0, 0.01, "open floor: spread as asked")


func test_sapphires_drop_by_chance_and_go_to_the_right_potion() -> void:
	var lucky: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	lucky.sapphire_chance = 1.0
	lucky.position = Vector2(150, 0)
	var unlucky: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	unlucky.sapphire_chance = 0.0
	unlucky.position = Vector2(250, 0)
	world.add_child(lucky)
	world.add_child(unlucky)
	await step(2)
	unlucky.die()
	var d := drops(world)
	assert_true(d.red_sapphire + d.blue_sapphire == 0, "0%: no sapphire")
	lucky.die()
	d = drops(world)
	assert_true(d.red_sapphire + d.blue_sapphire == 1, "100%: one sapphire")
	collect_drops(world)
	assert_true(GameState.sapphires.health + GameState.sapphires.mana == 1, "red → health, blue → mana")
	GameState.sapphires = {"health": 0, "mana": 0}
	Pickup.give(Pickup.Kind.RED_SAPPHIRE, 1)
	Pickup.give(Pickup.Kind.BLUE_SAPPHIRE, 2)
	assert_true(GameState.sapphires.health == 1 and GameState.sapphires.mana == 2, "red → health, blue → mana")
	assert_true(Pickup.text(Pickup.Kind.BLUE_SAPPHIRE, 2) == "+2 blue sapphires", "popup text")
