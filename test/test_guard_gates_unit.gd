extends TestCase
## GuardGate and Barricade piece by piece, and how they stand in the Cemetery
## (test_guard_gates.gd has the big picture). In the small room the floor top is y = 0 and
## the gate stands at x = 100.

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const DESERTER := "res://scenes/enemies/deserter.tscn"
const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "jump"]
const GATES := ["GuardGateChapel", "GuardGateHill", "GuardGateCatacombs"]

var world: Node2D
var player: Player
var level: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")
	GameState.set_flag("met_wanderer")
	world = Node2D.new()
	tree.root.add_child(world)


func after_each() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	tree.paused = false
	world.queue_free()
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(2)


func _room() -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(1200, 32)
	shape.position = Vector2(0, 16)
	body.add_child(shape)
	world.add_child(body)
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	await step(3)


func _guard(x: float) -> Enemy:
	var e: Enemy = load(DESERTER).instantiate()
	e.position = Vector2(x, 0)
	world.add_child(e)
	return e


func _gate(guards: Array[Enemy], from_right := false) -> GuardGate:
	var gate := GuardGate.new()
	gate.gate_id = "test"
	gate.guards = guards
	gate.from_right = from_right
	gate.position = Vector2(100, 0)
	world.add_child(gate)
	return gate


func _load_level(keep: Array = []) -> void:
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)
	if not keep.is_empty():
		for e in level.get_children():
			if e is Enemy and not e is Boss and not String(e.name) in keep:
				e.queue_free()
		await step(2)


# ---------- The gate ----------

func test_it_opens_when_the_last_guard_is_gone_however_he_went() -> void:
	await _room()
	var a := _guard(-300)
	var b := _guard(-400)
	var gate := _gate([a, b])
	await step(5)
	assert_true(not gate.is_opening(), "shut while both live")
	a.free()  # gone without dying
	await step(5)
	assert_true(not gate.is_opening(), "shut while one lives")
	b.die()
	await step(3)
	assert_true(gate.is_opening(), "opens")
	assert_true(GameState.has_flag("gate:test"), "and is remembered at once")
	await step(int(gate.open_time * 60) + 5)
	assert_true(not is_instance_valid(gate), "then it is gone")


func test_a_guard_who_fell_far_below_counts_as_beaten() -> void:
	await _room()
	var guard := _guard(0.0)
	guard.set_physics_process(false)
	var guards: Array[Enemy] = [guard]
	var gate := _gate(guards)
	player.global_position = Vector2(-300, 0)
	guard.global_position.y = 60.0
	await step(5)
	assert_true(not gate.is_opening(), "a little lower: he still counts")
	guard.global_position.y = 352.0
	await step(5)
	assert_true(gate.is_opening(), "in the caves below, out of reach: the gate opens")


func test_an_open_gate_is_in_the_save_file_and_does_not_come_back() -> void:
	await _room()
	_gate([])
	await step(3)
	GameState.flags = {}
	assert_true(GameState.load_game(), "there is a save")
	assert_true(GameState.has_flag("gate:test"), "with the open gate in it")
	var again := _gate([_guard(-300)])
	await step(2)
	assert_true(not is_instance_valid(again), "no gate, though its guard is back")


func test_it_opens_only_for_a_knight_close_behind_it() -> void:
	# [from_right, where the knight is, does it open?]
	for case in [[false, Vector2(60, 0), false], [false, Vector2(140, 0), true], [false, Vector2(260, 0), false],
			[true, Vector2(140, 0), false], [true, Vector2(60, 0), true]]:
		await _room()
		player.global_position = case[1]
		var gate := _gate([_guard(-500)], case[0])
		await step(3)
		assert_true(gate.is_opening() == case[2], "from_right %s, knight at %s: opens %s" % case)
		GameState.flags.erase("gate:test")
		for c in world.get_children():
			c.free()


func test_a_knight_high_above_it_does_not_open_it() -> void:
	await _room()
	var gate := _gate([_guard(-500)])
	for i in 30:
		player.global_position = Vector2(140, -160)
		await step(1)
	assert_true(not gate.is_opening(), "still shut")


func test_the_hint_shows_only_at_the_shut_gate() -> void:
	await _room()
	var gate := _gate([_guard(-500)])
	var hint: Label = gate.get_node("Prompt")
	await step(2)
	assert_true(not hint.visible, "100 px away: no hint")
	player.global_position = Vector2(70, 0)
	await step(2)
	assert_true(hint.visible and hint.text.contains("guards"), "at the gate he reads what to do")
	gate.open()
	assert_true(not hint.visible, "gone once it opens")


func test_no_enemy_gets_past_a_shut_gate() -> void:
	await _room()
	var e := _guard(20)
	e.detect_range = 600.0
	e.lose_range = 800.0
	var gate := _gate([e])
	for i in 300:
		player.hurtbox.invincible = true
		player.global_position = Vector2(300, 0)
		await step(1)
	assert_true(not gate.is_opening(), "(shut)")
	assert_true(e.global_position.x < 92.0, "he waits at it (x %.0f)" % e.global_position.x)


# ---------- The barricade ----------

func test_a_barricade_stops_a_runner_but_not_a_jumper() -> void:
	await _room()
	var b := Barricade.new()
	b.position = Vector2(100, 0)
	world.add_child(b)
	Input.action_press("move_right")
	await step(90)
	assert_true(player.global_position.x < 86.0, "running, he is stopped (x %.0f)" % player.global_position.x)
	Input.action_press("jump")
	await step(60)
	assert_true(player.global_position.x > 114.0, "one jump and he is over (x %.0f)" % player.global_position.x)


# ---------- In the Cemetery ----------

func test_guards_stand_on_the_near_side_and_never_get_out() -> void:
	for gate_name in GATES:
		await _load_level()
		var gate: GuardGate = level.get_node(gate_name)
		for e in gate.guards:
			assert_true((gate.global_position.x - e.global_position.x) * gate.way() > 24.0, "%s: %s stands before it" % [gate_name, e.name])
			e.detect_range = 500.0
			e.lose_range = 600.0
			e.detect_height = 200.0
		level.player.hurtbox.invincible = true
		for i in 400:  # the knight, too far behind it to open it, calls them
			level.player.global_position = gate.global_position + Vector2(gate.way() * (GuardGate.BEHIND + 20.0), -1)
			level.player.velocity = Vector2.ZERO
			await step(1)
		assert_true(is_instance_valid(gate) and not gate.is_opening(), "%s: still shut, so no guard fell or got stuck" % gate_name)
		if is_instance_valid(gate):
			for e in gate.guards:
				assert_true((gate.global_position.x - e.global_position.x) * gate.way() > 8.0, "%s: %s is still on his side" % [gate_name, e.name])
		level.free()


func test_barricades_stand_on_the_floor_away_from_shrines() -> void:
	await _load_level()
	var shrines := level.get_children().filter(func(c): return c is Shrine)
	for b in level.get_children():
		if not b is Barricade:
			continue
		for side in [-1.0, 1.0]:
			var foot: Vector2 = b.global_position + Vector2(side * b.size.x / 2.0, 0)
			var ray := PhysicsRayQueryParameters2D.create(foot + Vector2(0, -4), foot + Vector2(0, 40), 1, [b.get_rid()])
			var hit := level.get_world_2d().direct_space_state.intersect_ray(ray)
			assert_true(not hit.is_empty() and absf(hit.position.y - foot.y) < 1.0, "%s stands on the floor" % b.name)
		for s in shrines:
			var d: Vector2 = (s.global_position - b.global_position).abs()
			assert_true(d.x >= 160.0 or d.y >= 100.0, "%s keeps clear of %s" % [b.name, s.name])


## As in test_hill_unit.gd: going up, just keep climbing; going down, let go when he throws.
func test_the_gates_hurler_can_be_dodged_on_the_ladder() -> void:
	await _load_level(["HurlerGate"])
	var p := level.player
	var ladder: Ladder = level.get_node("RidgeLadder")
	for trip in [["move_up", ladder.bottom()], ["move_down", ladder.global_position.y]]:
		for rock in level.get_children().filter(func(c): return c is Rock):
			rock.free()
		p.global_position = Vector2(ladder.global_position.x, trip[1])
		p.velocity = Vector2.ZERO
		await step(10)
		p.health.restore_full()
		Input.action_press(trip[0])
		for i in 300:
			await step(1)
			var rocks := level.get_children().filter(func(c): return c is Rock)
			if trip[0] == "move_down" and not rocks.is_empty() and p.machine.is_in(&"Climb"):
				Input.action_release("move_down")
				Input.action_press("move_right")
				Input.action_press("jump")
			if i > 5 and p.machine.is_in(&"Move") and p.is_on_floor():
				break
		for action in ACTIONS:
			Input.action_release(action)
		assert_near(p.health.current, p.health.max_health, 0.01, "%s: unhurt" % trip[0])


func test_the_gates_ram_leaves_a_knight_on_the_ladder_alone() -> void:
	await _load_level(["RamGate", "HurlerGate"])
	level.get_node("HurlerGate").set_physics_process(false)
	var p := level.player
	var ladder: Ladder = level.get_node("RidgeLadder")
	p.global_position = Vector2(ladder.global_position.x, ladder.bottom())
	await step(5)
	Input.action_press("move_up")
	for i in 300:
		await step(1)
		if i > 5 and p.machine.is_in(&"Move") and p.is_on_floor():
			break
	Input.action_release("move_up")
	assert_near(p.global_position.y, ladder.global_position.y, 2.0, "he gets to the top")
	assert_near(p.health.current, p.health.max_health, 0.01, "unhurt")


func test_the_map_shows_a_shut_gate_and_the_barricades() -> void:
	await _load_level()
	for open in [false, true]:
		if open:
			level.get_node("GuardGateHill").open()
		var map := MapScreen.open(level)
		var picture := map._bake_ground()
		var at := func(world_pos: Vector2) -> Color: return picture.get_pixelv(Vector2i(map._to_picture(world_pos)))
		assert_true((at.call(Vector2(-1690, -800)) == MapScreen.ROCK) == (not open), "the hill gate, open %s" % open)
		assert_true(at.call(Vector2(-1690, -950)) == Color.BLACK, "but not the unseen wall above it")
		assert_true(at.call(level.get_node("Barricade1").global_position + Vector2(0, -12)) == MapScreen.ROCK, "a barricade")
		tree.paused = false
		map.free()
