extends TestCase
## Carrion Crow: sits on its perch until the knight comes near, caws (the warning),
## dives in a straight line at where he stands, then flies back up above him for
## another dive. Dies in one or two hits.
## Floor top is y = 0 (x -800..800). The knight stands at x = 0.

const CROW := "res://scenes/enemies/crow.tscn"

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
	world.add_child(player)
	tree.root.add_child(world)
	await step(5)


func after_each() -> void:
	world.queue_free()
	await step(1)
	clear_audio()


func _crow(at: Vector2) -> Enemy:
	var e: Enemy = load(CROW).instantiate()
	e.position = at
	world.add_child(e)
	return e


func _swoop(e: Enemy) -> Node:
	return e.machine.get_node("Swoop")


func _wait_for(e: Enemy, state: StringName, max_frames := 240) -> void:
	for i in max_frames:
		if e.machine.is_in(state):
			return
		await step(1)


## Waits until the crow has finished its caw and is diving.
func _wait_for_dive(e: Enemy) -> void:
	for i in 240:
		if e.machine.is_in(&"Swoop") and e.hitbox.is_active():
			return
		await step(1)


# ---------- On the perch ----------

func test_a_crow_sits_still_while_the_knight_is_far() -> void:
	var e := _crow(Vector2(400, -80))
	await step(120)
	assert_true(e.machine.is_in(&"Patrol"), "still perched")
	assert_true(e.sprite.animation == &"perch", "shows the perched frame")
	assert_true(e.global_position.distance_to(Vector2(400, -80)) < 0.01, "has not moved at all")
	assert_true(not e.hitbox.is_active(), "and is harmless")


func test_a_crow_ignores_a_knight_far_below_its_perch() -> void:
	var e := _crow(Vector2(50, -80 - e_height()))
	await step(30)
	assert_true(e.machine.is_in(&"Patrol"), "close sideways but too far below: still perched")


## Just more than the crow's detect_height (read from the scene).
func e_height() -> float:
	var e: Enemy = load(CROW).instantiate()
	var h := e.detect_height
	e.free()
	return h


func test_a_crow_flies_and_does_not_block_the_knight() -> void:
	var e := _crow(Vector2(400, -80))
	await step(2)
	assert_true(e.flying, "a flyer")
	assert_true(not e.get_collision_layer_value(3), "not solid: the knight walks through it")


func test_a_perched_crow_that_is_hit_takes_off() -> void:
	var e := _crow(Vector2(400, -80))
	await step(2)
	e.hurtbox.receive_hit(make_hit(world, 5.0, e.global_position + Vector2(-10, 0)))
	assert_true(e.machine.is_in(&"Hover"), "woken by the hit")
	await step(2)
	assert_true(e.sprite.animation == &"fly", "flapping")


# ---------- Caw, then dive ----------

func test_a_crow_caws_before_it_dives() -> void:
	var e := _crow(Vector2(100, -70))
	await step(3)
	assert_true(e.machine.is_in(&"Swoop"), "the knight is near: it attacks")
	assert_true(e.sprite.animation == &"caw", "first the caw")
	assert_true(not e.hitbox.is_active(), "no danger yet")
	assert_true(e.base_color != e.normal_color(), "tinted as a warning")
	await step(int(_swoop(e).flare_time * 60) - 6)
	assert_true(e.sprite.animation == &"caw", "still cawing just before the half second is up")
	assert_true(e.global_position.distance_to(Vector2(100, -70)) < 0.01, "and still on its perch")
	assert_near(player.health.current, player.health.max_health, 0.001, "no damage during the warning")


func test_the_dive_hits_a_knight_who_stands_still() -> void:
	var e := _crow(Vector2(100, -70))
	await _wait_for_dive(e)
	assert_true(e.sprite.animation == &"dive", "the diving frame")
	assert_true(e.facing() < 0.0, "facing the way it dives")
	assert_true(e.base_color == e.normal_color(), "warning tint off")
	await step(40)
	assert_near(player.health.current, player.health.max_health - _swoop(e).swoop_damage, 0.001, "the dive pecks him once")


func test_the_dive_goes_where_the_knight_stood_and_misses_if_he_moved() -> void:
	var e := _crow(Vector2(100, -70))
	await _wait_for_dive(e)
	player.global_position.x = -300
	await step(60)
	assert_near(player.health.current, player.health.max_health, 0.001, "he moved away: no damage")
	assert_true(e.global_position.x > -100.0, "the crow did not follow him mid-dive (x %.0f)" % e.global_position.x)


func test_after_a_dive_the_crow_climbs_back_up_and_dives_again() -> void:
	var e := _crow(Vector2(100, -70))
	var swoops := [0]
	e.machine.state_changed.connect(func(s): if s == &"Swoop": swoops[0] += 1)
	await _wait_for_dive(e)
	player.hurtbox.invincible = true  # only watching where it flies
	await _wait_for(e, &"Hover")
	assert_true(e.machine.is_in(&"Hover"), "the dive is over")
	await step(2)
	assert_true(e.sprite.animation == &"fly", "flapping")
	var highest := 0.0
	for i in 300:
		if swoops[0] >= 2:
			break
		highest = minf(highest, e.global_position.y)
		await step(1)
	assert_true(highest < player.global_position.y - 60.0, "it climbed back above the knight (y %.0f)" % highest)
	assert_true(swoops[0] >= 2, "and went for another dive")


func test_a_crow_goes_home_when_the_knight_leaves() -> void:
	var e := _crow(Vector2(100, -70))
	await _wait_for(e, &"Hover")
	player.global_position.x = -700  # far past its lose_range
	await step(300)
	assert_true(e.machine.is_in(&"Hover"), "no more dives")
	assert_true(e.global_position.distance_to(Vector2(100, -70)) < 12.0, "back at its perch (%s)" % e.global_position)


func test_a_parried_crow_falls_to_the_ground_stunned() -> void:
	var e := _crow(Vector2(100, -70))
	await _wait_for_dive(e)
	e.on_parried()
	assert_true(e.machine.is_in(&"Stagger"), "stunned")
	assert_true(e.sprite.animation == &"stunned", "shows the hit frame")
	assert_true(not e.hitbox.is_active(), "harmless")
	await step(40)
	assert_true(e.global_position.y > -15.0, "it dropped to the floor (y %.0f)" % e.global_position.y)


# ---------- Death ----------

func test_one_light_lance_hit_does_not_kill_a_crow_but_two_do() -> void:
	var e := _crow(Vector2(400, -80))
	await step(2)
	e.hurtbox.receive_hit(make_hit(world, player.light_damage, e.global_position + Vector2(-10, 0)))
	assert_true(not e.machine.is_in(&"Dead"), "alive after one")
	e.hurtbox.receive_hit(make_hit(world, player.light_damage, e.global_position + Vector2(-10, 0)))
	assert_true(e.machine.is_in(&"Dead"), "dead after two")
	assert_true(drops(world).ashes == e.ashes_reward, "drops its Ashes")
	await step(40)
	assert_true(not is_instance_valid(e), "removed after the death puff")


func test_one_heavy_lance_hit_kills_a_crow() -> void:
	var e := _crow(Vector2(400, -80))
	await step(2)
	e.hurtbox.receive_hit(make_hit(world, player.heavy_damage, e.global_position + Vector2(-10, 0)))
	assert_true(e.machine.is_in(&"Dead"), "dead in one")
