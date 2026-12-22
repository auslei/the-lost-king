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
