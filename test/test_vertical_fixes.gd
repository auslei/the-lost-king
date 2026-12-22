extends TestCase
## Fixes from the code review of the vertical world: a fog gate you enter from the right, its
## wall height, a parried rock, a ram that gives up on a knight on another level, and a
## patrolling deserter who notices a hit on his shield.
## The room: a flat floor, top at y = 0 (x -800..800), walls at both ends. The knight stands at x = 0.

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	for box in [Rect2(-800, 0, 1600, 32), Rect2(-832, -400, 32, 432), Rect2(800, -400, 32, 432)]:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = box.size
		shape.shape = rect
		shape.position = box.position + box.size / 2.0
		body.add_child(shape)
		world.add_child(body)
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	tree.root.add_child(world)
	await step(5)


func after_each() -> void:
	world.queue_free()
	await step(1)
	clear_audio()


func _spawn(path: String, at: Vector2) -> Node2D:
	var e: Node2D = load(path).instantiate()
	e.position = at
	world.add_child(e)
	return e


func _gate(from_right: bool) -> FogGate:
	var boss: Boss = _spawn("res://scenes/bosses/bell_warden.tscn", Vector2(-300 if from_right else 300, 0))
	var gate: FogGate = load("res://scenes/world/fog_gate.tscn").instantiate()
	gate.boss = boss
	gate.from_right = from_right
	gate.wall_height = 160.0
	world.add_child(gate)
	return gate


func test_a_gate_entered_from_the_right_puts_the_knight_on_its_left() -> void:
	var gate := _gate(true)
	await step(3)
	assert_true(gate.get_node("Zone/Shape").position.x > 0.0, "the button spot is on the right side")
	player.global_position = Vector2(20, 0)
	await step(3)
	gate.enter()
	assert_near(player.global_position.x, -gate.step_through, 0.01, "he steps through to the left")
	assert_true(gate.boss.awake, "and the boss wakes")


func test_a_normal_gate_still_goes_left_to_right() -> void:
	var gate := _gate(false)
	await step(3)
	assert_true(gate.get_node("Zone/Shape").position.x < 0.0, "the button spot is on the left side")
	gate.enter()
	assert_near(player.global_position.x, gate.step_through, 0.01, "he steps through to the right")


func test_the_gates_wall_is_as_tall_as_asked() -> void:
	var gate := _gate(false)
	await step(3)
	var wall: CollisionShape2D = gate.get_node("Wall/Shape")
	assert_near(wall.shape.size.y, 160.0, 0.01, "wall height")
	assert_near(wall.position.y, -80.0, 0.01, "standing on the floor")
	var other: FogGate = load("res://scenes/world/fog_gate.tscn").instantiate()
	other.boss = gate.boss
	world.add_child(other)
	await step(2)
	assert_near(other.get_node("Wall/Shape").shape.size.y, 400.0, 0.01, "another gate keeps its own (default) height")


func test_a_parried_rock_flies_back_and_hits_the_hurler() -> void:
	player.hurtbox.invincible = true
	var hurler: Enemy = _spawn("res://scenes/enemies/hurler.tscn", Vector2(200, 0))
	var full := hurler.health.current
	var rock: Rock = null
	for i in 400:
		await step(1)
		for child in world.get_children():
			if child is Rock:
				rock = child
		if rock and rock.global_position.distance_to(player.global_position + Vector2(0, -16)) < 60.0:
			break
	assert_true(rock != null, "a rock was thrown")
	if rock == null:
		return
	rock.on_parried()
	for i in 120:
		await step(1)
		if hurler.health.current < full:
			break
	assert_true(hurler.health.current < full, "the rock came back down its own arc onto the hurler")


func test_a_ram_gives_up_on_a_knight_on_another_level() -> void:
	player.hurtbox.invincible = true
	var ram: Enemy = _spawn("res://scenes/enemies/ram.tscn", Vector2(200, 0))
	for i in 200:
		await step(1)
		if ram.machine.is_in(&"Chase"):
			break
	assert_true(ram.machine.is_in(&"Chase"), "it saw him and started its charge")
	player.set_physics_process(false)  # hold him in the air, as if on a ledge far above
	var patrolling := false
	for i in 600:
		player.global_position = Vector2(ram.global_position.x + 60.0, -300.0)
		await step(1)
		if ram.machine.is_in(&"Patrol"):
			patrolling = true
			break
	assert_true(patrolling, "with the knight 300 px above, it goes back to pacing instead of charging for ever")


func test_a_patrolling_deserter_notices_a_hit_on_his_shield() -> void:
	player.global_position = Vector2(100, 0)  # 200 px away: too far to be seen, near enough to be chased
	player.hurtbox.invincible = true
	var d: Enemy = _spawn("res://scenes/enemies/deserter.tscn", Vector2(300, 0))
	await step(10)
	assert_true(d.machine.is_in(&"Patrol"), "he is pacing")
	var front := d.global_position + Vector2(d.facing() * 20.0, -20)
	d.hurtbox.receive_hit(make_hit(world, 10.0, front))
	await step(1)
	assert_true(not d.machine.is_in(&"Patrol"), "a blocked hit from afar makes him come looking")


func test_a_hurler_throws_at_a_knight_right_above_it_instead_of_shoving_air() -> void:
	player.hurtbox.invincible = true
	var hurler: Enemy = _spawn("res://scenes/enemies/hurler.tscn", Vector2(200, 0))
	player.set_physics_process(false)  # hold him in the air, as if on a ledge above it
	var threw := false
	for i in 300:
		player.global_position = Vector2(180, -110)
		await step(1)
		assert_true(not hurler.machine.is_in(&"Shove"), "it never shoves at a knight 110 px above")
		if hurler.machine.is_in(&"Throw"):
			threw = true
			break
	assert_true(threw, "it throws a rock up at him")


func test_the_wardens_shock_waves_die_with_him() -> void:
	player.hurtbox.invincible = true
	var warden: Boss = _spawn("res://scenes/bosses/bell_warden.tscn", Vector2(300, 0))
	await step(3)
	warden.wake()
	warden.phase = 2
	warden.machine.change_to(&"Toll")
	var waves := func() -> int:
		var n := 0
		for child in world.get_children():
			if child is ShockWave and not child.is_queued_for_deletion():
				n += 1
		return n
	for i in 240:
		await step(1)
		if waves.call() > 0:
			break
	assert_true(waves.call() > 0, "the toll sent out a wave")
	warden.health.take_damage(warden.health.max_health * 2.0)
	warden.die()
	await step(2)
	assert_true(waves.call() == 0, "no wave is left once he is beaten")


func test_the_wardens_arena_is_closed_on_the_village_side_too() -> void:
	GameState.set_flag("intro_seen")
	var level: Node = load("res://scenes/levels/cemetery.tscn").instantiate()
	tree.root.add_child(level)
	await step(4)
	var east: FogGate = level.get_node_or_null("FogGateEast")
	assert_true(east != null and east.from_right and east.boss == level.get_node("BellWarden"), "a second gate, entered from the right, wakes the warden")
	if east:
		assert_true(east.global_position.x > level.get_node("BellWarden").global_position.x, "it stands between him and the village")
	for name in ["Deserter5", "Crow6"]:
		assert_true(level.get_node_or_null(name) == null, "%s no longer waits at the Chapel shrine" % name)
	var shrine: Node2D = level.get_node("ChapelShrine")
	for child in level.get_children():
		if child is Enemy and not child is Boss and absf(child.global_position.y - shrine.global_position.y) < 120.0:
			assert_true(absf(child.global_position.x - shrine.global_position.x) > 160.0, "%s keeps clear of the shrine" % child.name)
	level.queue_free()
	await step(1)
