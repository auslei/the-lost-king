extends TestCase
## Acceptance tests for docs/completed/enemies-gates-20261225.md: parry, leap and throw.
## Floor top is y = 0 (x -800..800). The knight stands at x = 0.
## (Developers: read-only. Only the Orchestrator changes this file, with the plan.)

const DESERTER := "res://scenes/enemies/deserter.tscn"
const SKELETON := "res://scenes/enemies/skeleton.tscn"
const THROWER := "res://scenes/enemies/spear_thrower.tscn"

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	tree.root.add_child(world)
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)


func after_each() -> void:
	Input.action_release("block")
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
	await step(5)


func _enemy(path: String, x: float) -> Enemy:
	assert_true(ResourceLoader.exists(path), "%s exists" % path)
	if not ResourceLoader.exists(path):
		return null
	var e: Enemy = load(path).instantiate()
	e.position = Vector2(x, 0)
	world.add_child(e)
	return e


## A soldier facing the knight, who is out of his spear's reach.
func _guarding() -> Enemy:
	await _floor()
	var e := _enemy(DESERTER, 90.0)
	await step(10)
	e.face_player()
	return e


## A real melee hit: made by the knight himself, from the soldier's front (or back).
func _strike(e: Enemy, damage: float, front := true) -> void:
	var side := e.facing() if front else -e.facing()
	var hit := make_hit(player, damage, e.global_position + Vector2(side * 20.0, -20))
	hit.owner = player
	e.hurtbox.receive_hit(hit)


func test_a_second_quick_hit_on_the_shield_is_parried() -> void:
	var e := await _guarding()
	var full := e.health.current
	_strike(e, 12.0)
	assert_true(not player.machine.is_in(&"Hurt"), "the first one is only blocked")
	await step(20)
	e.face_player()
	assert_true(not e.machine.is_in(&"Attack"), "(he is still guarding)")
	_strike(e, 12.0)
	await step(1)
	assert_true(player.machine.is_in(&"Hurt"), "the second one stuns the knight")
	assert_near(player.health.current, player.health.max_health, 0.01, "without hurting him")
	assert_near(e.health.current, full, 0.01, "and does nothing to the soldier")
	var struck := false
	for i in 30:
		struck = struck or e.machine.is_in(&"Attack")
		await step(1)
	assert_true(struck, "who strikes back")


func test_after_a_pause_it_is_a_plain_block_again() -> void:
	var e := await _guarding()
	_strike(e, 12.0)
	e.set_physics_process(true)
	for i in 80:
		player.global_position = Vector2(e.global_position.x - 120.0, 0)  # he stays out of reach
		await step(1)
	e.face_player()
	_strike(e, 12.0)
	await step(1)
	assert_true(not player.machine.is_in(&"Hurt"), "no parry: he waited")


func test_a_strong_hit_or_one_from_behind_still_beats_the_shield() -> void:
	var e := await _guarding()
	_strike(e, 12.0)
	await step(5)
	_strike(e, 30.0)
	assert_true(e.machine.is_in(&"Stagger"), "his guard breaks, ready to parry or not")
	assert_true(not player.machine.is_in(&"Hurt"), "and the knight is not stunned")
	e.queue_free()
	await step(2)
	var other := _enemy(DESERTER, 90.0)
	await step(5)
	other.face_player()
	var full := other.health.current
	_strike(other, 12.0)
	_strike(other, 12.0, false)
	assert_true(other.health.current < full, "a hit in the back lands")


func test_a_thrown_weapon_is_blocked_but_never_parried() -> void:
	var e := await _guarding()
	for i in 3:
		e.face_player()
		e.hurtbox.receive_hit(make_hit(world, 8.0, e.global_position + Vector2(e.facing() * 20.0, -20)))
		await step(8)
	assert_true(not player.machine.is_in(&"Hurt"), "the knight is not stunned from afar")
	assert_near(e.health.current, e.health.max_health, 0.01, "the shield stopped them")


func test_soldiers_and_skeletons_leap_onto_a_ledge_after_a_crouch() -> void:
	for path in [DESERTER, SKELETON]:
		_block(Rect2(-60, -56, 120, 16))
		_block(Rect2(-800, 0, 1600, 32))
		player.global_position = Vector2(0, -56)
		await step(5)
		var e := _enemy(path, 130.0)
		var crouch := 0
		var up := false
		for i in 600:
			player.hurtbox.invincible = true
			player.global_position = Vector2(-40, -56)
			await step(1)
			if e.machine.is_in(&"Leap") and e.is_on_floor() and e.global_position.y > -4.0:
				crouch += 1
			if e.is_on_floor() and absf(e.global_position.y + 56.0) < 4.0:
				up = true
				break
		assert_true(up, "%s gets up to him" % path.get_file())
		assert_true(crouch >= 9, "%s crouches first (%d frames)" % [path.get_file(), crouch])
		e.free()
		for body in world.get_children():
			if body is StaticBody2D:
				body.free()


func test_they_leap_a_small_gap_but_not_into_a_pit() -> void:
	# [the gap's width, do they cross?]
	for case in [[40.0, true], [260.0, false]]:
		var gap: float = case[0]
		_block(Rect2(-400, 0, 400, 32))
		_block(Rect2(gap, 0, 500, 32))
		player.global_position = Vector2(-90, 0)
		await step(5)
		var e := _enemy(DESERTER, gap + 40.0)
		e.detect_range = 600.0
		e.lose_range = 700.0
		var crossed := false
		for i in 420:
			player.hurtbox.invincible = true
			await step(1)
			crossed = crossed or (e.global_position.x < -4.0 and e.is_on_floor())
			assert_true(e.global_position.y < 40.0, "gap %d: he never falls in" % gap)
			if e.global_position.y >= 40.0:
				break
		assert_true(crossed == case[1], "gap %d: crossed %s" % [gap, crossed])
		e.free()
		for body in world.get_children():
			if body is StaticBody2D:
				body.free()


func test_jumping_over_a_soldier_makes_him_leap() -> void:
	await _floor()
	var e := _enemy(DESERTER, 110.0)
	await step(10)
	player.hurtbox.invincible = true
	var leapt := false
	for tries in 4:
		player.global_position = Vector2(e.global_position.x - 60.0, 0)
		await step(3)
		Input.action_press("move_right")
		Input.action_press("jump")
		for i in 40:
			await step(1)
			leapt = leapt or e.machine.is_in(&"Leap")
		Input.action_release("jump")
		Input.action_release("move_right")
		await step(60)
	assert_true(leapt, "he goes up in front of him")


func test_a_spear_thrower_warns_then_throws_from_afar_and_it_can_be_blocked() -> void:
	await _floor()
	var e := _enemy(THROWER, 200.0)
	if e == null:
		return
	var warned := 0
	var spear: Node2D = null
	for i in 400:
		await step(1)
		if e.machine.is_in(&"Throw") and spear == null:
			warned += 1
		for n in world.get_children():
			if n.scene_file_path.ends_with("/spear.tscn"):
				spear = n
		if spear:
			break
	assert_true(spear != null, "he throws a spear")
	assert_true(warned >= 24, "after a wind-up you can see (%d frames)" % warned)
	assert_true(e.distance_to_player() > 100.0, "from a distance")
	player.update_facing(1.0)
	await step(2)
	Input.action_press("block")
	for i in 120:
		await step(1)
	assert_true(not player.machine.is_in(&"Hurt"), "a raised shield stops it")
	assert_true(player.health.current > player.health.max_health - e.attack_damage, "at a lower cost than a full hit")


func test_a_spear_that_is_not_dodged_hurts_and_a_spear_thrower_has_a_shield() -> void:
	await _floor()
	var e := _enemy(THROWER, 200.0)
	if e == null:
		return
	for i in 500:
		await step(1)
		if player.health.current < player.health.max_health:
			break
	assert_true(player.health.current < player.health.max_health, "standing still, he is hit")
	e.machine.change_to(&"Chase")
	e.face_player()
	var full := e.health.current
	_strike(e, 12.0)
	assert_near(e.health.current, full, 0.01, "his shield blocks like any soldier's")
