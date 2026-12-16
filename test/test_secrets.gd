extends TestCase
## Secrets: breakable walls (scenes/world/breakable_wall.tscn) and once-only
## treasure (scenes/world/treasure.tscn). A "reload" = building a fresh world;
## GameState (flags, wallet) carries over, as it does between level loads.
## World: a solid floor with its top at y = 0, the player at x = 0.

const ACTIONS := ["move_left", "move_right", "attack_light"]

var world: Node2D
var player: Player


func before_each() -> void:
	await _build()


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	if is_instance_valid(world):
		world.queue_free()
	await step(1)


## Fresh world with a 2x4 wall at x = 40..72 (id "test_wall") and, if asked, a treasure.
func _build(treasure := false, wall_id := "test_wall") -> void:
	world = Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(800, 32)
	shape.shape = rect
	shape.position = Vector2(0, 16)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	var wall: BreakableWall = load("res://scenes/world/breakable_wall.tscn").instantiate()
	wall.name = "Wall"
	wall.wall_id = wall_id
	wall.position = Vector2(40, -64)
	world.add_child(wall)
	if treasure:
		var t: Treasure = load("res://scenes/world/treasure.tscn").instantiate()
		t.name = "Treasure"
		t.once_id = "test_gem"
		t.kind = Pickup.Kind.SHARD
		t.amount = 2
		t.position = Vector2(-100, -40)
		world.add_child(t)
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	tree.root.add_child(world)
	await step(10)


func _rebuild(treasure := false) -> void:
	world.free()
	await _build(treasure)


func wall() -> BreakableWall:
	return world.get_node_or_null("Wall")


## One light attack, waited out.
func _swing() -> void:
	Input.action_press("attack_light")
	await step(2)
	Input.action_release("attack_light")
	await step(45)


## A hit "from the player" without swinging (its owner is the player).
func _player_hit() -> Hitbox:
	var hit := make_hit(player, 10.0, player.global_position)
	hit.owner = player
	return hit


func _walk_right() -> void:
	Input.action_press("move_right")
	await step(60)
	Input.action_release("move_right")


# ---------- Breakable wall ----------

func test_wall_blocks_until_broken() -> void:
	await _walk_right()
	assert_true(player.global_position.x < 34.0, "the wall stops you (x %.1f)" % player.global_position.x)
	assert_true(wall().collision_layer == 1, "solid like the world")


func test_wall_takes_exactly_hits_to_break_then_lets_you_through() -> void:
	await _walk_right()  # up against the wall, facing it
	var focus_before := player.focus.current
	await _swing()
	await _swing()
	assert_true(is_instance_valid(wall()), "still standing after 2 hits")
	assert_true(wall().hits_taken == 2, "took 2 hits (got %d)" % wall().hits_taken)
	assert_true(not GameState.has_flag("wall:test_wall"), "not broken yet")
	await _swing()
	await step(2)
	assert_true(wall() == null, "third hit crumbles it")
	assert_true(GameState.has_flag("wall:test_wall"), "remembered as broken")
	assert_near(player.focus.current, focus_before, 0.01, "hitting a wall gives no Focus")
	await _walk_right()
	assert_true(player.global_position.x > 80.0, "walks through the gap (x %.1f)" % player.global_position.x)


func test_broken_wall_stays_broken_after_reload() -> void:
	for i in 3:
		wall().get_node("Hurtbox").receive_hit(_player_hit())
	await step(2)
	assert_true(wall() == null, "broken")
	GameState.reset()
	GameState.load_game()  # the flag made it into the save file
	assert_true(GameState.has_flag("wall:test_wall"), "flag saved")
	await _rebuild()
	assert_true(wall() == null, "still gone after a reload")
	await _walk_right()
	assert_true(player.global_position.x > 80.0, "the way stays open")


func test_unbroken_wall_is_back_after_reload() -> void:
	wall().get_node("Hurtbox").receive_hit(_player_hit())
	await _rebuild()
	assert_true(wall() != null, "an unbroken wall is still there")
	assert_true(wall().hits_taken == 0, "and starts fresh")


func test_enemy_hits_dont_count() -> void:
	var enemy_hit := make_hit(world, 10.0, Vector2(30, -20))  # no owner: not the player's
	wall().get_node("Hurtbox").receive_hit(enemy_hit)
	assert_true(wall().hits_taken == 0, "only the player's hits count")
	wall().get_node("Hurtbox").receive_hit(_player_hit())
	assert_true(wall().hits_taken == 1, "the player's hit counts")


func test_enemy_attacks_cant_reach_the_wall() -> void:
	var hurtbox: Area2D = wall().get_node("Hurtbox")
	assert_true(hurtbox.collision_layer == 16, "on the enemy-hurtbox layer, where the player's attacks look")
	var skel: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	world.add_child(skel)
	await step(1)
	assert_true(skel.hitbox.collision_mask & 16 == 0, "enemy hitboxes don't look at that layer")


func test_wall_without_id_breaks_but_isnt_remembered() -> void:
	await _rebuild_with_id("")
	for i in 3:
		wall().get_node("Hurtbox").receive_hit(_player_hit())
	await step(2)
	assert_true(wall() == null, "breaks")
	assert_true(not GameState.has_flag("wall:"), "no flag without an id")
	await _rebuild_with_id("")
	assert_true(wall() != null, "comes back on reload")


func _rebuild_with_id(id: String) -> void:
	world.free()
	await _build(false, id)


# ---------- Treasure ----------

func test_treasure_appears_on_the_floor() -> void:
	await _rebuild(true)
	await step(30)
	assert_true(drops(world).shard == 2, "a 2-shard pickup lies there")
	var pickup: Pickup = world.get_node("Treasure").pickup
	assert_near(pickup.global_position.y, 0.0, 0.5, "fell to the floor")


func test_collecting_treasure_gives_it_and_remembers() -> void:
	await _rebuild(true)
	await step(30)
	player.global_position = Vector2(-100, 0)
	await step(3)
	assert_true(GameState.shards == 2, "got the shards")
	assert_true(drops(world).shard == 0, "picked up")
	assert_true(GameState.has_flag("treasure:test_gem"), "remembered")
	assert_true(world.get_node_or_null("Treasure") == null, "treasure node gone")
	GameState.reset()
	GameState.load_game()
	assert_true(GameState.has_flag("treasure:test_gem"), "flag is in the save file")
	assert_true(GameState.shards == 2, "and so are the shards")


func test_collected_treasure_is_gone_after_reload() -> void:
	await _rebuild(true)
	await step(30)
	player.global_position = Vector2(-100, 0)
	await step(3)
	await _rebuild(true)
	await step(30)
	assert_true(drops(world).shard == 0, "doesn't come back")
	assert_true(world.get_node_or_null("Treasure") == null, "treasure removed itself")


func test_uncollected_treasure_is_back_after_reload() -> void:
	await _rebuild(true)
	await step(30)
	await _rebuild(true)
	await step(30)
	assert_true(drops(world).shard == 2, "still there to find")
	assert_true(not GameState.has_flag("treasure:test_gem"), "not marked as taken")


func test_treasure_freed_or_removed_while_loading_is_harmless() -> void:
	var t: Treasure = load("res://scenes/world/treasure.tscn").instantiate()
	t.once_id = "test_freed"
	world.add_child(t)
	t.free()  # gone before the physics step it waits for
	await step(3)
	assert_true(drops(world).shard == 0, "nothing placed")
	assert_true(not GameState.has_flag("treasure:test_freed"), "nothing remembered")
	# Taken out of the level (not freed yet) before that step: must not try to place itself.
	var t2: Treasure = load("res://scenes/world/treasure.tscn").instantiate()
	t2.once_id = "test_removed"
	world.add_child(t2)
	world.remove_child(t2)
	await step(3)
	assert_true(t2.pickup == null, "nothing placed")
	assert_true(not GameState.has_flag("treasure:test_removed"), "nothing remembered")
	t2.free()


## A treasure in thin air (no floor below), added to the world.
func _treasure_in_the_air(id: String) -> void:
	var t: Treasure = load("res://scenes/world/treasure.tscn").instantiate()
	t.once_id = id
	t.kind = Pickup.Kind.SHARD
	t.amount = 2
	t.position = Vector2(2000, -40)  # the floor ends at x = 400
	world.add_child(t)
	await step(3)


func test_treasure_without_id_gives_nothing() -> void:
	await _treasure_in_the_air("")
	assert_true(GameState.shards == 0, "no payout")
	assert_true(drops(world).shard == 0, "no pickup")


func test_treasure_over_no_floor_pays_once() -> void:
	await _treasure_in_the_air("test_air")
	assert_true(GameState.shards == 2, "paid at once")
	assert_true(GameState.has_flag("treasure:test_air"), "remembered")
	await _rebuild()
	await _treasure_in_the_air("test_air")
	assert_true(GameState.shards == 2, "not paid again after a reload")
