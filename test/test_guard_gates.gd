extends TestCase
## Acceptance tests for docs/completed/enemies-gates-20261225.md: the gates and who guards them.
## (Developers: read-only. Only the Orchestrator changes this file, with the plan.)

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const ACTIONS := ["move_left", "move_right", "jump", "dodge"]
const GATES := ["GuardGateChapel", "GuardGateHill", "GuardGateCatacombs"]

var level: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")
	GameState.set_flag("met_wanderer")


func after_each() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(2)


func _load() -> void:
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)
	level.player.hurtbox.invincible = true


func _gate(gate_name: String) -> Node2D:
	return level.get_node_or_null(gate_name) as Node2D


## +1 if you go right through this gate, -1 if left.
func _way(gate: Node2D) -> float:
	return -1.0 if gate.from_right else 1.0


func _floor_y(at: Vector2) -> float:
	var ray := PhysicsRayQueryParameters2D.create(at, at + Vector2(0, 400), 1)
	var hit := level.get_world_2d().direct_space_state.intersect_ray(ray)
	return at.y if hit.is_empty() else hit.position.y


func test_running_jumping_and_rolling_never_gets_past_a_gate() -> void:
	for gate_name in GATES:
		await _load()
		var gate := _gate(gate_name)
		assert_true(gate != null, "%s is there" % gate_name)
		if gate:
			var way := _way(gate)
			var x := gate.global_position.x
			var p := level.player
			p.global_position = Vector2(x - way * 40.0, gate.global_position.y - 4.0)
			var key := "move_right" if way > 0.0 else "move_left"
			Input.action_press(key)
			var past := false
			for i in 600:
				var act := "jump" if (i / 60) % 2 == 0 else "dodge"
				if i % 30 == 0:
					Input.action_press(act)
				elif i % 30 == 25:
					Input.action_release("jump")
					Input.action_release("dodge")
				await step(1)
				p.hurtbox.invincible = true
				past = past or (p.global_position.x - x) * way > 20.0
			assert_true(not past, "%s: he stays on the near side" % gate_name)
			assert_true(_gate(gate_name) != null, "%s is still shut" % gate_name)
		for action in ACTIONS:
			Input.action_release(action)
		level.free()


func test_a_gate_is_too_tall_to_jump_from_anything_near_it() -> void:
	await _load()
	for gate_name in GATES:
		var gate := _gate(gate_name)
		assert_true(gate != null, "%s is there" % gate_name)
		if gate == null:
			continue
		var highest := gate.global_position.y
		for piece in level.get_children():
			if piece is OneWayPlatform and absf(piece.global_position.x - gate.global_position.x) < 200.0 and piece.global_position.y > gate.global_position.y - 260.0:
				highest = minf(highest, piece.global_position.y)
		# Just above the best jump from there, the way must still be closed.
		var y := highest - level.player.jump_height - 8.0
		var ray := PhysicsRayQueryParameters2D.create(Vector2(gate.global_position.x - 40.0, y), Vector2(gate.global_position.x + 40.0, y), 1)
		ray.hit_from_inside = true
		assert_true(not level.get_world_2d().direct_space_state.intersect_ray(ray).is_empty(), "%s blocks the way at y %d" % [gate_name, y])


func test_a_gate_opens_when_its_guards_are_dead_and_stays_open() -> void:
	for gate_name in GATES:
		await _load()
		var gate := _gate(gate_name)
		assert_true(gate != null, "%s is there" % gate_name)
		if gate == null:
			level.free()
			continue
		var guards: Array = gate.guards.duplicate()
		assert_true(guards.size() >= 2, "%s has at least two guards" % gate_name)
		for i in guards.size():
			assert_true(_gate(gate_name) != null, "%s: shut while a guard lives (%d dead)" % [gate_name, i])
			guards[i].die()
			await step(5)
		await step(60)
		assert_true(_gate(gate_name) == null, "%s: open" % gate_name)
		level.free()
		await _load()
		await step(5)
		assert_true(_gate(gate_name) == null, "%s: still open when you come back" % gate_name)
		level.free()


func test_a_gate_opens_from_its_far_side() -> void:
	for gate_name in GATES:
		await _load()
		var gate := _gate(gate_name)
		assert_true(gate != null, "%s is there" % gate_name)
		if gate:
			var way := _way(gate)
			level.player.global_position = gate.global_position + Vector2(way * 60.0, -4.0)
			await step(10)
			Input.action_press("move_left" if way > 0.0 else "move_right")
			await step(120)
			assert_true(_gate(gate_name) == null, "%s: open for a knight coming from behind" % gate_name)
		for action in ACTIONS:
			Input.action_release(action)
		level.free()


func test_the_captain_and_a_spear_thrower_guard_the_chapel_road() -> void:
	await _load()
	var gate := _gate("GuardGateChapel")
	assert_true(gate != null, "the gate is there")
	if gate:
		assert_true(level.get_node("DeserterCaptain") in gate.guards, "the captain is one of its guards")
		assert_true(gate.guards.any(func(e): return e.scene_file_path.ends_with("spear_thrower.tscn")), "so is a spear thrower")
		assert_true(gate.global_position.x < (level.get_node("ChapelShrine") as Node2D).global_position.x, "it stands before the chapel shrine")


func test_no_land_enemy_waits_at_a_shrine() -> void:
	await _load()
	for shrine in level.get_children():
		if not shrine is Shrine:
			continue
		for e in level.get_children():
			if e is Enemy and not e is Boss:
				var d: Vector2 = (e.global_position - shrine.global_position).abs()
				assert_true(d.x >= 160.0 or d.y >= 100.0, "%s keeps away from %s" % [e.name, shrine.name])


func test_there_are_barricades_and_more_enemies() -> void:
	await _load()
	var barricades := 0
	var enemies := 0
	for n in level.get_children():
		if n.get_script() and n.get_script().resource_path.ends_with("barricade.gd"):
			barricades += 1
			assert_true(n is StaticBody2D, "%s is solid" % n.name)
		if n is Enemy and not n is Boss:
			enemies += 1
	assert_true(barricades >= 3, "barricades on the map (%d)" % barricades)
	assert_true(enemies >= 39, "more enemies than the 33 before (%d)" % enemies)
