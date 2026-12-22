extends TestCase
## Crag Ram: paces, paws the ground when it sees the knight, then charges in a straight line.
## A wall stuns it ("Stagger"); a ledge or the end of its run just stops it.
## Flat room: floor top at y = 0 (x -800..800), walls at both ends, knight at x = 0 facing right.
## Hill room (same hill as test_slopes.gd, right half only), going right from x = 0:
##   x    0..160   flat floor, top at y = 0
##   x  160..224   45-degree ramp up to y = -64
##   x  224..320   flat shelf at y = -64
##   x  320..448   gentle ramp up to y = -128
##   x  448..544   flat top at y = -128, then a ledge: nothing beyond x = 544

const RAM := "res://scenes/enemies/ram.tscn"
const SOURCE := 0
const GRASS := Vector2i(5, 4)
const BODY := Vector2i(5, 5)
const STEEP := Vector2i(14, 4)
const GENTLE_LOW := Vector2i(16, 4)
const GENTLE_HIGH := Vector2i(17, 4)
const EDGE_X := 544.0

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	tree.root.add_child(world)


func after_each() -> void:
	Input.action_release("block")
	world.queue_free()
	await step(1)
	clear_audio()


func _box(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = rect.size
	shape.shape = r
	shape.position = rect.position + rect.size / 2.0
	body.add_child(shape)
	world.add_child(body)


func _knight(at: Vector2) -> void:
	player = load("res://scenes/player/player.tscn").instantiate()
	player.position = at
	world.add_child(player)
	await step(5)


func _flat_room() -> void:
	for rect in [Rect2(-800, 0, 1600, 32), Rect2(-832, -400, 32, 432), Rect2(800, -400, 32, 432)]:
		_box(rect)
	await _knight(Vector2.ZERO)


func _hill_room(knight_at: Vector2) -> void:
	var ground := TileMapLayer.new()
	ground.tile_set = load("res://scenes/levels/cemetery_tileset.tres")
	for col in 10:
		_column(ground, col, 0, GRASS)
	for i in 4:
		_column(ground, 10 + i, -1 - i, STEEP)
	for col in range(14, 20):
		_column(ground, col, -4, GRASS)
	for i in 4:
		_column(ground, 20 + 2 * i, -5 - i, GENTLE_LOW)
		_column(ground, 21 + 2 * i, -5 - i, GENTLE_HIGH)
	for col in range(28, 34):
		_column(ground, col, -8, GRASS)
	world.add_child(ground)
	await _knight(knight_at)


func _column(ground: TileMapLayer, col: int, row: int, top: Vector2i) -> void:
	ground.set_cell(Vector2i(col, row), SOURCE, top)
	for y in range(row + 1, 2):
		ground.set_cell(Vector2i(col, y), SOURCE, BODY)


func _ram(at: Vector2) -> Enemy:
	var e: Enemy = load(RAM).instantiate()
	e.position = at
	world.add_child(e)
	return e


func _phase(e: Enemy) -> int:
	return e.machine.current._phase


func _wait_for(e: Enemy, state: StringName, max_frames := 300) -> void:
	for i in max_frames:
		if e.machine.is_in(state):
			return
		await step(1)


## Runs until the charge (the "Chase" state) reaches `phase` (1 charging, 2 recovering) or the state changes.
func _wait_for_phase(e: Enemy, phase: int, max_frames := 300) -> void:
	for i in max_frames:
		if not e.machine.is_in(&"Chase") or _phase(e) == phase:
			return
		await step(1)


func test_a_ram_paces_and_ignores_a_far_knight() -> void:
	await _flat_room()
	var e := _ram(Vector2(500, 0))
	await step(150)
	assert_true(e.machine.is_in(&"Patrol"), "far knight: keeps pacing")
	assert_true(absf(e.global_position.x - 500.0) > 1.0, "it walks")
	assert_near(player.health.current, player.health.max_health, 0.001, "no damage")


func test_a_ram_paws_the_ground_before_it_charges() -> void:
	await _flat_room()
	var e := _ram(Vector2(200, 0))
	await _wait_for(e, &"Chase")
	assert_true(e.machine.is_in(&"Chase") and _phase(e) == 0, "seen: it starts with the wind-up")
	assert_true(e.sprite.animation == &"paw", "pawing the ground (%s)" % e.sprite.animation)
	assert_true(e.base_color != e.normal_color(), "glows red as a warning")
	await step(int(e.telegraph_time * 60) - 4)
	assert_true(_phase(e) == 0, "still pawing just before the wind-up ends")
	assert_near(e.global_position.x, 200.0, 2.0, "it has not moved yet")
	assert_near(player.health.current, player.health.max_health, 0.001, "no damage during the warning")
	await _wait_for_phase(e, 1)
	await step(12)
	assert_true(e.velocity.x < -player.run_speed, "then it charges faster than he runs (vx %.0f)" % e.velocity.x)
	assert_true(e.base_color == e.normal_color(), "the red glow is gone")


func test_a_charge_hurts_and_throws_the_knight_back() -> void:
	await _flat_room()
	var e := _ram(Vector2(200, 0))
	var full := player.health.current
	var thrown := 0.0
	for i in 300:
		await step(1)
		if player.health.current < full:
			thrown = player.velocity.x
			break
	assert_near(player.health.current, full - e.attack_damage, 0.001, "the horns do the ram's damage, once")
	assert_true(thrown < -player.knockback_speed * 1.5, "he is thrown back the way the ram runs, harder than a normal hit (vx %.0f)" % thrown)
	await step(60)
	assert_near(player.health.current, full - e.attack_damage, 0.001, "one charge hurts only once")
	assert_true(player.global_position.x < -30.0, "he ended up well back from where he stood (x %.0f)" % player.global_position.x)


func test_a_blocked_charge_does_not_throw_the_knight() -> void:
	await _flat_room()
	var e := _ram(Vector2(200, 0))
	Input.action_press("block")
	var full := player.health.current
	var worst := 0.0
	for i in 300:
		await step(1)
		worst = maxf(worst, absf(player.velocity.x))
		if player.health.current < full and e.global_position.x < -60.0:
			break
	Input.action_release("block")
	assert_true(player.health.current < full, "a block still lets a little through")
	assert_true(player.health.current > full - e.attack_damage, "but less than the full hit")
	assert_true(worst < player.knockback_speed, "and he keeps his feet (fastest %.0f)" % worst)


func test_a_charging_ram_can_be_rolled_through_and_is_solid_again_after() -> void:
	await _flat_room()
	var e := _ram(Vector2(200, 0))
	await _wait_for(e, &"Chase")
	assert_true(e.get_collision_layer_value(3), "solid while it paws")
	await _wait_for_phase(e, 1)
	player.hurtbox.invincible = true  # as if rolling
	assert_true(not e.get_collision_layer_value(3) and not e.get_collision_mask_value(2), "not solid while charging")
	await _wait_for_phase(e, 2)
	assert_true(e.global_position.x < -20.0, "it ran through where he stands (x %.0f)" % e.global_position.x)
	await step(20)
	assert_true(e.get_collision_layer_value(3), "solid again once the charge is over and it is clear of him")
	assert_near(player.health.current, player.health.max_health, 0.001, "the roll saved him")


func test_a_charge_into_a_wall_stuns_the_ram_and_opens_it_to_a_critical() -> void:
	await _flat_room()
	player.global_position = Vector2(700, 0)
	player.hurtbox.invincible = true
	await step(2)
	var e := _ram(Vector2(500, 0))
	await _wait_for(e, &"Stagger", 400)
	assert_true(e.machine.is_in(&"Stagger"), "the wall left it staggered")
	assert_true(e.global_position.x > 760.0, "right at the wall (x %.0f)" % e.global_position.x)
	assert_true(e.sprite.animation == &"stunned", "shows its dazed picture (%s)" % e.sprite.animation)
	assert_true(not e.hitbox.is_active(), "its horns are harmless now")
	var before := e.health.current
	e.hurtbox.receive_hit(make_hit(world, 5.0, e.global_position + Vector2(-20, -10)))
	await step(2)
	assert_near(e.health.current, before - 5.0 * e.critical_multiplier, 0.001, "a hit on the dazed ram is a critical")
	assert_true(not e.machine.is_in(&"Stagger"), "which wakes it up")


func test_a_charge_runs_out_after_its_distance_without_a_stun() -> void:
	await _flat_room()
	player.hurtbox.invincible = true
	var e := _ram(Vector2(-250, 0))
	var charge: Node = e.machine.get_node("Chase")
	var staggered := [false]
	e.machine.state_changed.connect(func(s): if s == &"Stagger": staggered[0] = true)
	await _wait_for(e, &"Chase")
	await _wait_for_phase(e, 1)
	var from := e.global_position.x
	await _wait_for_phase(e, 2)
	assert_true(e.machine.is_in(&"Chase") and _phase(e) == 2, "the charge ended by itself: it is recovering")
	assert_near(e.global_position.x - from, charge.charge_distance, 12.0, "after its full distance")
	assert_true(not e.hitbox.is_active(), "horns off while it skids")
	await step(40)
	assert_near(e.velocity.x, 0.0, 0.1, "it skidded to a stop")
	assert_true(e.global_position.x < 700.0, "long before the wall (x %.0f)" % e.global_position.x)
	await step(int(e.recover_time * 60))
	assert_true(not staggered[0], "never staggered")
	assert_true(e.machine.is_in(&"Chase") and _phase(e) == 0, "he is still near: it paws again")


func test_a_ram_that_lost_the_knight_goes_back_to_pacing() -> void:
	await _flat_room()
	player.hurtbox.invincible = true
	var e := _ram(Vector2(-250, 0))
	await _wait_for(e, &"Chase")
	await _wait_for_phase(e, 2)
	player.global_position = Vector2(-780, 0)  # far behind it now
	await _wait_for(e, &"Patrol")
	assert_true(e.machine.is_in(&"Patrol"), "nobody near after the charge: back to pacing")


func test_a_ram_charges_up_slopes_without_taking_them_for_walls() -> void:
	await _hill_room(Vector2(280, -64))  # the knight waits on the shelf, above the steep ramp
	var e := _ram(Vector2(60, 0))
	var staggered := [false]
	e.machine.state_changed.connect(func(s): if s == &"Stagger": staggered[0] = true)
	var full := player.health.current
	for i in 300:
		await step(1)
		if player.health.current < full:
			break
	assert_true(player.health.current < full, "the charge came up the 45-degree ramp and hit him")
	assert_true(e.global_position.y < -40.0, "the ram is up the hill (y %.0f)" % e.global_position.y)
	await _wait_for_phase(e, 2)
	assert_true(not staggered[0], "a slope is not a wall: no stun")
	assert_true(e.global_position.y < -100.0, "it ran on up the gentle ramp too (y %.0f)" % e.global_position.y)


func test_a_charge_stops_at_a_ledge_without_falling_or_a_stun() -> void:
	await _hill_room(Vector2(530, -128))  # the knight stands at the very edge of the top
	player.hurtbox.invincible = true
	var e := _ram(Vector2(250, -64))
	var staggered := [false]
	e.machine.state_changed.connect(func(s): if s == &"Stagger": staggered[0] = true)
	await _wait_for(e, &"Chase")
	await _wait_for_phase(e, 1)
	await _wait_for_phase(e, 2)
	assert_true(e.machine.is_in(&"Chase") and _phase(e) == 2, "the charge ended at the ledge: recovering")
	await step(90)
	assert_true(e.global_position.x > 500.0 and e.global_position.x <= EDGE_X, "it stopped at the edge (x %.0f)" % e.global_position.x)
	assert_near(e.global_position.y, -128.0, 2.0, "still on top, it did not fall")
	assert_true(not staggered[0], "a ledge is not a wall: no stun")


func test_a_ram_dies_and_pays_ashes() -> void:
	await _flat_room()
	var e := _ram(Vector2(500, 0))
	await step(5)
	e.hurtbox.receive_hit(make_hit(world, 999.0, e.global_position + Vector2(-20, -10)))
	await step(2)
	assert_true(e.machine.is_in(&"Dead"), "dead")
	assert_true(drops(world)["ashes"] >= e.ashes_reward, "it dropped its ashes (%s)" % [drops(world)])
	await step(60)
	assert_true(not is_instance_valid(e), "and is gone after the puff")
