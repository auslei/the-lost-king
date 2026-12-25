extends TestCase
## The soldiers' parry, leap and spear, branch by branch (test_soldier_moves.gd has the big picture).
## Floor top is y = 0. The knight starts at x = 0.

const DESERTER := "res://scenes/enemies/deserter.tscn"
const THROWER := "res://scenes/enemies/spear_thrower.tscn"
const ACTIONS := ["block", "jump", "move_left", "move_right"]

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	tree.root.add_child(world)
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)


func after_each() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	world.queue_free()
	await step(1)
	clear_audio()


func _block(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)
	world.add_child(body)


func _floor() -> void:
	_block(Rect2(-800, 0, 1600, 32))


func _enemy(path: String, x: float, y := 0.0) -> Enemy:
	var e: Enemy = load(path).instantiate()
	e.position = Vector2(x, y)
	world.add_child(e)
	return e


## A light melee hit by the knight on the soldier's raised shield.
func _strike(e: Enemy, damage := 12.0) -> void:
	e.face_player()
	var hit := make_hit(player, damage, e.global_position + Vector2(e.facing() * 20.0, -20))
	hit.owner = player
	e.hurtbox.receive_hit(hit)


func _knife_hit(e: Enemy) -> void:
	var knife: Node2D = load("res://scenes/player/knife.tscn").instantiate()
	knife.setup(e.global_position + Vector2(e.facing() * 20.0, -20), Vector2.ZERO, 30.0)
	world.add_child(knife)
	e.hurtbox.receive_hit(knife.hitbox)
	knife.free()


func _spears() -> Array:
	return world.get_children().filter(func(c): return c is Spear)


# ---------- Parry ----------

func test_after_a_block_he_stands_behind_his_shield_then_attacks() -> void:
	_floor()
	var e := _enemy(DESERTER, 56.0)
	await step(2)
	_strike(e)
	var x := e.global_position.x
	await step(int(e.guard_time * 60) - 4)
	assert_true(e.machine.is_in(&"Chase"), "in reach, but he waits behind his shield")
	assert_near(e.global_position.x, x, 1.0, "standing still")
	await step(20)
	assert_true(e.machine.is_in(&"Attack") or e.global_position.x < x, "then he comes on again")


func test_a_parry_uses_up_the_readiness() -> void:
	_floor()
	var e := _enemy(DESERTER, 100.0)
	await step(2)
	assert_near(e.parry_left, 0.0, 0.001, "not ready before the first hit")
	_strike(e)
	assert_near(e.parry_left, e.parry_memory, 0.001, "ready after a block")
	_strike(e)
	assert_near(e.parry_left, 0.0, 0.001, "used up by the parry")
	e.machine.change_to(&"Chase")
	player.machine.change_to(&"Move")
	_strike(e)
	assert_true(not player.machine.is_in(&"Hurt"), "the next one is a plain block")


func test_the_daggers_thrown_knife_still_breaks_his_guard() -> void:
	for ready in [false, true]:
		await _floor()
		var e := _enemy(DESERTER, 90.0)
		await step(10)
		e.face_player()
		e.parry_left = e.parry_memory if ready else 0.0
		_knife_hit(e)
		assert_true(e.machine.is_in(&"Stagger"), "30 damage breaks it (ready to parry: %s)" % ready)
		assert_true(not player.machine.is_in(&"Hurt"), "and a knife is never parried")
		e.free()


func test_the_strike_back_is_real_but_there_is_time_to_block_it() -> void:
	for blocks in [false, true]:
		_floor()
		player.global_position = Vector2.ZERO
		player.update_facing(1.0)
		player.health.restore_full()
		await step(3)
		var e := _enemy(DESERTER, 56.0)
		await step(1)
		_strike(e)
		await step(1)
		_strike(e)
		assert_true(player.machine.is_in(&"Hurt"), "parried")
		var free_at := -1
		var struck_at := -1
		for i in 120:
			await step(1)
			if free_at < 0 and player.machine.is_in(&"Move"):
				free_at = i
				if blocks:
					Input.action_press("block")
			if e.hitbox.is_active():
				struck_at = i
				break
		assert_true(free_at > 0 and struck_at - free_at >= 18, "free %d frames before the strike" % (struck_at - free_at))
		await step(int(e.strike_time * 60) + 2)
		var lost := player.health.max_health - player.health.current
		if blocks:
			assert_true(lost < e.attack_damage * 0.5, "a raised shield takes most of it (%.0f)" % lost)
		else:
			assert_near(lost, e.attack_damage, 0.001, "standing still, he is hit")
		Input.action_release("block")
		for c in world.get_children():
			if c != player:
				c.free()


# ---------- Leap ----------

## Steps until it leaps; false if it never does.
func _leaps(e: Enemy, frames: int) -> bool:
	for i in frames:
		player.hurtbox.invincible = true
		await step(1)
		if e.machine.is_in(&"Leap"):
			return true
	return false


func test_no_leap_height_no_leap_and_a_high_ledge_is_out_of_reach() -> void:
	# [the ledge's height, leap_height, does he leap?]
	for case in [[56.0, 72.0, true], [56.0, 0.0, false], [80.0, 72.0, false]]:
		_floor()
		_block(Rect2(-60, -case[0], 120, 16))
		player.global_position = Vector2(-40, -case[0])
		await step(5)
		var e := _enemy(DESERTER, 120.0)
		e.leap_height = case[1]
		e.detect_height = 120.0
		e.detect_range = 300.0
		e.lose_range = 400.0
		assert_true(await _leaps(e, 240) == case[2], "ledge %d, leap_height %d: leaps %s" % case)
		for c in world.get_children():
			if c != player:
				c.free()


func test_he_comes_up_through_a_one_way_ledge() -> void:
	_floor()
	var ledge: OneWayPlatform = load("res://scenes/world/platform.tscn").instantiate()
	ledge.position = Vector2(-64, -56)
	ledge.width_tiles = 8
	world.add_child(ledge)
	player.global_position = Vector2(0, -56)
	await step(5)
	var e := _enemy(DESERTER, 30.0)  # under the ledge
	await step(1)
	assert_true(await _leaps(e, 120), "he leaps")
	await step(70)
	assert_near(e.global_position.y, -56.0, 2.0, "and stands on it")


func test_he_leaps_a_low_wall_but_not_a_high_one() -> void:
	for case in [[26.0, true], [120.0, false]]:
		_floor()
		_block(Rect2(60, -case[0], 28, case[0]))
		player.global_position = Vector2(-20, 0)
		await step(3)
		var e := _enemy(DESERTER, 130.0)
		e.detect_range = 300.0
		e.lose_range = 400.0
		var over := false
		for i in 300:
			player.hurtbox.invincible = true
			await step(1)
			over = over or (e.global_position.x < 60.0 and e.is_on_floor())
		assert_true(over == case[1], "a wall of %d px: over it %s" % [case[0], over])
		for c in world.get_children():
			if c != player:
				c.free()


func test_he_does_not_leap_when_the_knight_jumps_away() -> void:
	_floor()
	player.global_position = Vector2(-10, 0)
	await step(3)
	var e := _enemy(DESERTER, 60.0)
	await step(2)
	Input.action_press("move_left")
	Input.action_press("jump")
	assert_true(not await _leaps(e, 40), "no leap at a knight going the other way")


func test_he_needs_a_rest_between_leaps() -> void:
	_floor()
	var e := _enemy(DESERTER, 100.0)
	await step(5)
	var leap: State = e.machine.get_node("Leap")
	leap._target = leap.HOP
	e.machine.change_to(&"Leap")
	for i in 120:
		await step(1)
		if not e.machine.is_in(&"Leap"):
			break
	assert_true(e.is_on_floor() and e.machine.is_in(&"Chase"), "he landed and goes on")
	player.hurtbox.invincible = true
	assert_true(not await _tempt(e), "too soon for another")
	await step(int(leap.pause_between * 60) + 2)
	assert_true(await _tempt(e), "but not later")


## The knight jumps at him from 60 px away. True if he leaps.
func _tempt(e: Enemy) -> bool:
	e.machine.change_to(&"Chase")
	player.global_position = Vector2(e.global_position.x - 60.0, -20)
	player.velocity = Vector2(130, -200)
	Input.action_press("move_right")
	await step(3)
	Input.action_release("move_right")
	return e.machine.is_in(&"Leap")


func test_pushed_during_the_crouch_he_does_not_leap_into_the_pit() -> void:
	_block(Rect2(-400, 0, 400, 32))
	_block(Rect2(40, 0, 500, 32))
	player.global_position = Vector2(-90, 0)
	await step(3)
	var e := _enemy(DESERTER, 80.0)
	e.detect_range = 300.0
	assert_true(await _leaps(e, 120), "he wants to cross")
	e.global_position.x = 200.0  # from here the other side is too far
	await step(60)
	assert_true(e.is_on_floor() and e.global_position.x > 40.0, "he stays on his side (%s)" % e.global_position)


# ---------- The spear ----------

func test_a_knight_in_the_way_does_not_knock_him_into_the_gap() -> void:
	_block(Rect2(-400, 0, 400, 32))
	_block(Rect2(40, 0, 500, 32))
	player.global_position = Vector2(-90, 0)
	player.hurtbox.invincible = true
	var e := _enemy(DESERTER, 80.0)
	e.detect_range = 600.0
	e.lose_range = 700.0
	var in_the_air := false
	for i in 300:
		await step(1)
		if e.machine.is_in(&"Leap") and not e.is_on_floor():
			in_the_air = true
			player.global_position = Vector2(20, -30)  # right in the middle of the gap
			player.velocity = Vector2.ZERO
		elif in_the_air:
			break
	assert_true(in_the_air, "he leapt")
	assert_true(e.is_on_floor() and e.global_position.x < 0.0, "and still got across (at %s)" % e.global_position)
	player.global_position = Vector2(-300, 0)
	await step(10)
	assert_true(e.get_collision_layer_value(3), "on the ground he is solid again")


func test_when_he_throws_and_when_he_does_not() -> void:
	_floor()
	var e := _enemy(THROWER, 200.0)
	e.set_physics_process(false)  # we only ask his Throw state
	await step(5)
	e.move_and_slide()
	e.velocity.y = 10.0
	e.move_and_slide()
	assert_true(e.is_on_floor(), "(he stands)")
	var throw: State = e.machine.get_node("Throw")
	assert_true(throw.wants_to_start(), "a knight 200 px away")
	player.global_position.x = 150.0
	assert_true(not throw.wants_to_start(), "not up close")
	player.global_position.x = -100.0
	assert_true(not throw.wants_to_start(), "not too far away")
	player.global_position = Vector2(0, -120)
	assert_true(not throw.wants_to_start(), "not at one high above")
	player.global_position = Vector2.ZERO
	_block(Rect2(90, -200, 16, 200))
	await step(2)
	assert_true(not throw.wants_to_start(), "not through a wall")


func test_he_does_not_throw_at_a_knight_on_a_ladder() -> void:
	_floor()
	var ladder: Ladder = load("res://scenes/world/ladder.tscn").instantiate()
	ladder.position = Vector2(0, -96)
	world.add_child(ladder)
	await step(3)
	player.machine.change_to(&"Climb", {"ladder": ladder})
	var e := _enemy(THROWER, 200.0)
	await step(30)
	assert_true(player.machine.is_in(&"Climb"), "(he hangs there)")
	assert_true(not e.machine.is_in(&"Throw"), "no spear at him")


func test_a_throw_is_called_off_when_the_knight_grabs_a_ladder() -> void:
	_floor()
	var ladder: Ladder = load("res://scenes/world/ladder.tscn").instantiate()
	ladder.position = Vector2(0, -112)
	ladder.height_tiles = 7
	world.add_child(ladder)
	var e := _enemy(THROWER, 180.0)
	for i in 300:
		await step(1)
		if e.machine.is_in(&"Throw"):
			break
	assert_true(e.machine.is_in(&"Throw"), "he winds up")
	await step(10)
	player.machine.change_to(&"Climb", {"ladder": ladder})
	for i in 90:
		await step(1)
		assert_true(_spears().is_empty(), "no spear at a knight on a ladder")
		if not _spears().is_empty():
			break


func test_his_shield_is_down_while_he_throws_and_he_pauses_between_throws() -> void:
	_floor()
	var e := _enemy(THROWER, 220.0)
	player.hurtbox.invincible = true
	for i in 60:
		await step(1)
		if e.machine.is_in(&"Throw"):
			break
	var full := e.health.current
	_strike(e, 5.0)
	assert_near(e.health.current, full - 5.0, 0.001, "a hit from the front lands")
	for i in 120:
		await step(1)
		if not e.machine.is_in(&"Throw"):
			break
	assert_true(e.machine.is_in(&"Chase"), "after the throw he comes closer")
	await step(30)
	assert_true(e.machine.is_in(&"Chase"), "and does not throw again at once")


func _spear(from: Vector2, velocity: Vector2) -> Spear:
	var spear: Spear = load("res://scenes/enemies/spear.tscn").instantiate()
	spear.setup(from, velocity, 16.0)
	world.add_child(spear)
	return spear


func test_a_spear_flies_point_first_and_breaks_on_a_wall() -> void:
	_floor()
	_block(Rect2(-120, -200, 16, 200))
	player.global_position = Vector2(300, 0)
	var spear := _spear(Vector2(100, -60), Vector2(-240, 0))
	await step(20)
	assert_near(spear.rotation, spear.velocity.angle(), 0.01, "turned the way it flies")
	await step(60)
	assert_true(_spears().is_empty(), "gone at the wall")


func test_a_parried_spear_flies_back_and_hurts_the_thrower() -> void:
	_floor()
	var e := _enemy(THROWER, 160.0)
	e.set_physics_process(false)
	await step(2)
	e.machine.change_to(&"Throw")  # his shield is down
	var spear := _spear(Vector2(60, -24), Vector2(-240, -10))
	await step(2)
	spear.hitbox.deactivate()
	spear.on_parried()
	await step(2)
	assert_true(spear.velocity.x > 0.0, "back it goes")
	assert_near(spear.rotation, spear.velocity.angle(), 0.01, "point first")
	await step(60)
	assert_near(e.health.current, e.health.max_health - 32.0, 0.001, "at double damage")
