extends TestCase
## The Horned Giant's details: how each move starts, hurts and ends, how he picks a move,
## and that he stays in his arena. (test_horned_giant.gd holds the acceptance tests.)
## A flat floor (top y = 0, x -600 to 600); the knight stands at x = 0.

const ACTIONS := ["move_left", "move_right", "block"]

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	_box(Rect2(-600, 0, 1200, 32))
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	tree.root.add_child(world)
	await step(3)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	world.queue_free()
	await step(1)
	clear_audio()


func _box(box: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = box.size
	shape.shape = rect
	shape.position = box.position + box.size / 2.0
	body.add_child(shape)
	world.add_child(body)


func _giant(x: float) -> HornedGiant:
	var g: HornedGiant = load("res://scenes/bosses/horned_giant.tscn").instantiate()
	g.position = Vector2(x, 0)
	world.add_child(g)
	await step(2)
	return g


## A giant who is awake and already doing `move`.
func _doing(x: float, move: StringName, phase := 1) -> HornedGiant:
	var g := await _giant(x)
	g.awake = true
	g.phase = phase
	g.machine.change_to(move)
	return g


func _hit(e: Enemy, damage: float) -> void:
	e.hurtbox.receive_hit(make_hit(world, damage, e.global_position + Vector2(-20, -30)))


func _lost() -> float:
	return player.health.max_health - player.health.current


func _was_in(e: Enemy, state: StringName, frames: int) -> bool:
	for i in frames:
		await step(1)
		if e.machine.is_in(state):
			return true
	return false


func _all(type: Variant) -> Array:
	return world.get_children().filter(func(n): return is_instance_of(n, type) and not n.is_queued_for_deletion())


# ---------- Set-up ----------

func test_tougher_than_the_warden_and_no_weapon() -> void:
	var g := await _giant(300)
	var w: BellWarden = load("res://scenes/bosses/bell_warden.tscn").instantiate()
	world.add_child(w)
	await step(1)
	assert_true(g.health.max_health > w.health.max_health, "more health")
	assert_true(g.attack_damage > w.attack_damage and g.slam_damage > w.slam_damage, "harder hits")
	assert_true(g.ashes_reward >= w.ashes_reward and g.rare_shard_reward >= w.rare_shard_reward, "pays as well")
	assert_true(g.drop_weapon == null, "no weapon")
	for anim in [&"stand", &"walk", &"windup", &"run", &"stunned", &"fists_up", &"fists_down", &"lift", &"thrown", &"roar", &"death"]:
		assert_true(g.sprite.sprite_frames.has_animation(anim), "has a picture for %s" % anim)


# ---------- Charge ----------

func test_a_shield_does_not_stop_the_charge() -> void:
	var g := await _doing(150, &"Charge")
	player.body.scale.x = 1.0
	Input.action_press("block")
	await step(110)
	assert_near(_lost(), g.attack_damage, 0.001, "full damage through a raised shield, once")


func test_a_charge_in_the_open_stops_by_itself() -> void:
	player.hurtbox.invincible = true
	var g := await _doing(300, &"Charge")
	assert_true(not await _was_in(g, &"Stalk", 130), "a long run")
	assert_true(await _was_in(g, &"Stalk", 120), "then he walks again")
	assert_near(300.0 - g.global_position.x, g.charge_distance, 60.0, "ran about charge_distance")
	assert_true(not g.hitbox.is_active(), "horns no longer hurt")


func test_a_charge_keeps_its_direction() -> void:
	player.hurtbox.invincible = true
	var g := await _doing(100, &"Charge")
	await step(int(g.telegraph_time * 60) + 5)
	player.global_position.x = 300.0  # behind him now
	await step(30)
	assert_true(g.global_position.x < 60.0 and g.facing() < 0.0, "he can't turn round mid-run")


func test_a_charge_stops_at_the_edge_of_the_arena() -> void:
	player.hurtbox.invincible = true
	player.global_position.x = -560.0
	var g := await _doing(-300, &"Charge")
	for i in 300:
		await step(1)
		if g.global_position.x < -600.0 or g.global_position.y > 2.0:
			break
	assert_true(g.global_position.x > -600.0 and g.is_on_floor(), "still on the floor (x %.0f)" % g.global_position.x)
	assert_true(not g.machine.is_in(&"Stagger"), "an edge is not a wall: no stun")


func test_he_does_not_follow_down_a_slope_or_drop() -> void:
	_box(Rect2(600, 40, 400, 32))  # a lower shelf: a normal enemy would step down to it
	player.global_position = Vector2(700, 40)
	player.hurtbox.invincible = true
	var g := await _giant(520)
	g.wake()
	for i in 900:
		await step(1)
		if g.global_position.y > 2.0:
			break
	assert_true(g.global_position.y < 2.0 and g.global_position.x < 600.0, "stays up in his arena")


func test_the_stun_is_a_long_opening_and_he_gets_up() -> void:
	player.hurtbox.invincible = true
	_box(Rect2(-132, -200, 32, 200))
	var g := await _doing(60, &"Charge")
	assert_true(await _was_in(g, &"Stagger", 120), "hits the wall")
	assert_true(g.sprite.animation == &"stunned" and not g.hitbox.is_active(), "down on one knee, harmless")
	assert_true(not await _was_in(g, &"Stalk", 90), "a long opening")
	assert_true(await _was_in(g, &"Stalk", 30), "then he gets up")


# ---------- Slam ----------

func test_slam_warns_hits_once_and_leaves_him_open() -> void:
	var g := await _doing(34, &"Slam")
	await step(int(g.slam_windup * 60) - 5)
	assert_near(_lost(), 0.0, 0.001, "no damage while the fists are up")
	await step(12)
	assert_near(_lost(), g.slam_damage, 0.001, "the slam lands")
	assert_true(not await _was_in(g, &"Stalk", 70), "a long recovery")
	assert_true(not g.slam_hitbox.is_active(), "harmless meanwhile")
	assert_true(await _was_in(g, &"Stalk", 30), "then he walks again")
	assert_near(_lost(), g.slam_damage, 0.001, "one slam = one hit")


func test_slam_misses_a_step_back_and_behind() -> void:
	for x in [62.0, -30.0]:
		player.global_position.x = 0.0
		var g := await _doing(40, &"Slam")
		await step(5)
		player.global_position.x = 40.0 - x
		await step(80)
		assert_near(_lost(), 0.0, 0.001, "knight %.0f px in front: missed" % x)
		g.queue_free()


func test_a_parried_slam_stuns_him() -> void:
	var g := await _doing(34, &"Slam")
	await step(int(g.slam_windup * 60) + 3)
	g.on_parried()
	assert_true(g.machine.is_in(&"Stagger") and not g.slam_hitbox.is_active(), "stunned, fists harmless")


# ---------- Throw ----------

func test_a_parried_boulder_flies_back_and_hits_him() -> void:
	for x in [160.0, 260.0, 420.0]:
		var g := await _doing(x, &"Throw")
		await step(int(g.throw_windup * 60) + 50)
		var boulders := _all(Rock)
		assert_true(boulders.size() == 1, "one boulder in the air")
		boulders[0].hitbox.deactivate()  # what the knight's parry does
		boulders[0].on_parried()
		await step(90)
		assert_near(g.health.max_health - g.health.current, g.boulder_damage * 2.0, 0.001, "double damage to him from %.0f px" % x)
		assert_near(_lost(), 0.0, 0.001, "none to the knight")
		g.queue_free()


func test_a_moving_knight_is_missed_and_he_goes_on() -> void:
	var g := await _doing(260, &"Throw")
	await step(int(g.throw_windup * 60) + 5)
	player.global_position.x = 70.0
	assert_true(await _was_in(g, &"Stalk", 120), "walks again")
	assert_near(_lost(), 0.0, 0.001, "aimed at where the knight was")


func test_his_rocks_go_when_he_is_beaten() -> void:
	var g := await _doing(260, &"Throw")
	await step(int(g.throw_windup * 60) + 10)
	assert_true(_all(Rock).size() == 1, "boulder in the air")
	g.die()
	await step(2)
	assert_true(_all(Rock).is_empty(), "gone with him")
	GameState.defeated_bosses.clear()  # or the next one would not appear
	g = await _doing(260, &"Rockfall", 2)
	await step(int(g.slam_windup * 60) + 10)
	assert_true(_all(RockWarning).size() == g.rock_count, "marks on the floor")
	await step(45)
	assert_true(_all(Rock).size() == g.rock_count, "rocks in the air")
	g.die()
	await step(2)
	assert_true(_all(Rock).is_empty() and _all(RockWarning).is_empty(), "all gone with him")


# ---------- Rockfall ----------

## Steps until the marks show, and returns them.
func _marks(g: HornedGiant) -> Array:
	for i in 120:
		await step(1)
		if not _all(RockWarning).is_empty():
			break
	assert_true(g.sprite.animation == &"fists_down", "they come when the fists hit the ground")
	return _all(RockWarning)


func test_marks_come_first_with_gaps_to_stand_in() -> void:
	var g := await _doing(300, &"Rockfall", 2)
	var marks := await _marks(g)
	assert_true(marks.size() == g.rock_count, "%d marks" % marks.size())
	var xs := marks.map(func(m): return m.position.x)
	assert_true(xs.any(func(x): return absf(x - player.global_position.x) < 1.0), "one where he stands")
	xs.sort()
	for i in xs.size() - 1:
		assert_true(xs[i + 1] - xs[i] > 40.0, "a gap between %.0f and %.0f" % [xs[i], xs[i + 1]])
	assert_true(marks.all(func(m): return absf(m.position.y) < 1.0), "drawn on the floor")
	await step(int(g.rock_warning_time * 60) - 4)
	assert_true(_all(Rock).is_empty(), "nothing falls during the warning")
	await step(8)
	assert_true(_all(Rock).size() == g.rock_count, "then they all fall")
	player.global_position.x += g.rock_spacing / 2.0
	g.machine.change_to(&"Roar")  # keep him busy
	await step(60)
	assert_near(_lost(), 0.0, 0.001, "safe between two rocks")
	assert_true(_all(RockWarning).is_empty() and _all(Rock).is_empty(), "all cleared up")


func test_rocks_beside_a_wall_or_an_edge_land_inside_the_arena() -> void:
	_box(Rect2(-60, -200, 32, 200))  # just behind the knight
	var g := await _doing(300, &"Rockfall", 2)
	var marks := await _marks(g)
	assert_true(marks.size() == g.rock_count, "still %d marks (%d)" % [g.rock_count, marks.size()])
	assert_true(marks.all(func(m): return m.position.x > -28.0), "none inside or behind the wall")
	g.queue_free()
	for m in marks:
		m.cancel()
	await step(2)
	player.global_position.x = 560.0
	g = await _doing(300, &"Rockfall", 2)
	marks = await _marks(g)
	assert_true(marks.size() == g.rock_count and marks.all(func(m): return m.position.x < 600.0), "none past the edge")


# ---------- Picking a move ----------

func test_close_he_slams_far_he_throws_or_charges() -> void:
	var g := await _giant(30)
	g.move_cooldown = 0.1
	g.wake()
	assert_true(await _was_in(g, &"Slam", 20), "close: slam")
	for pair in [[1.0, &"Throw"], [0.0, &"Charge"]]:
		g.position.x = 300.0
		g.throw_chance = pair[0]
		g.machine.change_to(&"Stalk")
		assert_true(await _was_in(g, pair[1], 20), "far, throw_chance %.0f: %s" % pair)


func test_never_the_same_far_move_three_times_running() -> void:
	var g := await _giant(300)
	g.throw_chance = 1.0
	var stalk = g.machine.get_node("Stalk")
	var picks := []
	for i in 6:
		picks.append(stalk._pick_far(g))
	assert_true(picks == [&"Throw", &"Throw", &"Charge", &"Throw", &"Throw", &"Charge"], str(picks))


func test_in_between_he_walks_then_loses_patience() -> void:
	var g := await _giant(100)
	g.chase_speed = 0.0  # as if the knight kept backing away
	g.wake()
	assert_true(not await _was_in(g, &"Charge", int((g.move_cooldown + g.patience) * 60) - 5), "waits first")
	assert_true(await _was_in(g, &"Charge", 10), "then charges")


func test_rockfall_only_in_phase_two_and_not_twice_running() -> void:
	var g := await _giant(300)
	player.hurtbox.invincible = true
	g.wake()
	assert_true(not await _was_in(g, &"Rockfall", 400), "never in phase 1")
	g.phase = 2
	g.machine.change_to(&"Stalk")
	assert_true(await _was_in(g, &"Rockfall", 70), "phase 2: at once")
	assert_true(await _was_in(g, &"Stalk", 180), "ends")
	assert_true(not await _was_in(g, &"Rockfall", 60), "then something else first")


func test_he_stands_still_once_the_knight_is_dead() -> void:
	var g := await _giant(200)
	g.wake()
	player.die()
	await step(30)
	var x := g.global_position.x
	await step(200)
	assert_true(g.machine.is_in(&"Stalk") and g.sprite.animation == &"stand", "just stands there")
	assert_near(g.global_position.x, x, 0.5, "doesn't move")


# ---------- Phase 2 and the end ----------

func test_the_roar_shields_him_then_ends() -> void:
	var g := await _giant(300)
	g.wake()
	_hit(g, g.health.max_health * 0.4)
	assert_true(g.phase == 1, "60% health: still phase 1")
	_hit(g, g.health.max_health * 0.15)
	assert_true(g.machine.is_in(&"Roar") and g.hurtbox.invincible, "roars, can't be hurt")
	await step(int(g.roar_time * 60) + 4)
	assert_true(not g.machine.is_in(&"Roar") and not g.hurtbox.invincible, "the roar ends")


func test_the_death_puff_is_his_size_and_he_is_removed() -> void:
	var g := await _giant(200)
	g.wake()
	g.die()
	assert_true(g.sprite.animation == &"death" and g.sprite.scale.x > 1.0, "a giant puff")
	await step(60)
	assert_true(not is_instance_valid(g), "removed")


func test_a_knight_pressed_against_a_tall_wall_is_still_hit_by_the_rockfall() -> void:
	for side: float in [-1.0, 1.0]:  # taller than the rocks start, like the fog gate
		_box(Rect2(300.0 if side > 0.0 else -332.0, -400, 32, 400))
	for side: float in [-1.0, 1.0]:
		player.health.heal(1000.0)
		player.global_position = Vector2(side * 293.0, 0)  # the knight is 14 wide: touching the wall
		var g := await _doing(0, &"Rockfall", 2)
		await step(60)
		assert_true(world.get_children().any(func(c): return c is RockWarning), "the marks are out")
		g.process_mode = Node.PROCESS_MODE_DISABLED  # only the rocks may hurt from here on
		var full := player.health.current
		await step(150)
		assert_true(player.health.current < full, "a rock reaches him at the %s wall" % ("right" if side > 0.0 else "left"))
		g.queue_free()
		await step(60)
