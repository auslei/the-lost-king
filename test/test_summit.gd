extends TestCase
## Acceptance tests for docs/completed/quests-map-summit-epic-20261225.md: feature 3, the summit, its arena and the villagers.
## (Developers: read-only. Only the Orchestrator changes this file, with the plan.)
## Scripts are loaded by path, so this file still compiles before they exist.

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const QUESTS := "res://scripts/quests.gd"

var level: Level


func after_each() -> void:
	tree.paused = false
	for a in ["interact", "open_map"]:
		if InputMap.has_action(a):
			Input.action_release(a)
	for c in tree.get_nodes_in_group("cutscene"):
		c.queue_free()
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(2)


func _load() -> void:
	GameState.set_flag("intro_seen")
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)
	level.player.hurtbox.invincible = true


## Leave and come back: the save file is written, forgotten and read again.
func _reload() -> void:
	GameState.save()
	level.queue_free()
	await step(2)
	GameState.reset()
	GameState.load_game()
	await _load()


## The quest functions (null and a failed check while they don't exist).
func _quests() -> GDScript:
	var there := ResourceLoader.exists(QUESTS)
	assert_true(there, "scripts/quests.gd exists")
	return load(QUESTS) if there else null


func _piece(name: String) -> Node:
	var n := level.get_node_or_null(name)
	assert_true(n != null, "the Cemetery has %s" % name)
	return n


## Presses through whatever scene is playing.
func _finish_scene() -> void:
	for i in 900:
		var d := tree.get_first_node_in_group("cutscene") as CutsceneDirector
		if d == null:
			return
		if d.box():
			d.box().press()
		await step(1)
	assert_true(false, "the scene ends")


func _talk(name: String) -> void:
	var npc := _piece(name) as Npc
	if npc == null:
		return
	level.player.global_position = npc.global_position + Vector2(-30, 0)
	await step(10)
	npc.talk()
	await step(2)
	await _finish_scene()
	await step(3)


func _beat(name: String) -> void:
	var boss := _piece(name) as Boss
	if boss:
		boss.wake()
		await step(2)
		boss.die()
		await step(5)
		collect_drops(level)


func _past_the_warden() -> void:
	GameState.defeated_bosses.append("bell_warden")
	GameState.set_flag("met_wanderer")
	await _load()


## Height of the floor under `x`, near the summit's height (INF = none).
func _floor(x: float, near_y: float) -> float:
	var ray := PhysicsRayQueryParameters2D.create(Vector2(x, near_y - 60.0), Vector2(x, near_y + 60.0), 1)
	var hit := level.get_world_2d().direct_space_state.intersect_ray(ray)
	return hit.position.y if hit else INF


func test_the_arena_is_wide_and_flat() -> void:
	await _past_the_warden()
	var arena := _piece("Markers/SummitArena") as Node2D
	if arena == null:
		return
	var at := arena.global_position
	var left := at.x
	var right := at.x
	while absf(_floor(left - 16.0, at.y) - at.y) < 2.0 and at.x - left < 2000.0:
		left -= 16.0
	while absf(_floor(right + 16.0, at.y) - at.y) < 2.0 and right - at.x < 2000.0:
		right += 16.0
	assert_true(right - left >= 600.0, "at least 600 px of flat floor (%d)" % (right - left))
	var gate := _piece("SummitFogGate") as Node2D
	var chest := _piece("ChestPeak") as Node2D
	if gate and chest:
		assert_true(chest.global_position.x < gate.global_position.x and absf(chest.global_position.y - at.y) < 4.0, "the chest stands in the arena, behind the gate")


func test_the_knight_is_told_where_to_ask() -> void:
	await _past_the_warden()
	var seal := _piece("SummitSeal") as Node2D
	if seal == null:
		return
	level.player.global_position = (_piece("Markers/SummitPath") as Node2D).global_position
	Input.action_press("move_left")
	for i in 240:
		await step(1)
		if CutsceneDirector.is_playing(tree):
			break
	Input.action_release("move_left")
	assert_true(CutsceneDirector.is_playing(tree), "at the rockfall the knight speaks")
	await step(3)
	var d := tree.get_first_node_in_group("cutscene") as CutsceneDirector
	var said := ""
	for i in 600:
		if not is_instance_valid(d):
			break
		if d.box():
			if not d.box().line_text() in said:
				said += " " + d.box().line_text()
			d.box().press()
		await step(1)
	assert_true("town" in said.to_lower() or "village" in said.to_lower() or "hollowmere" in said.to_lower(), "he thinks of the people in town (%s)" % said)


func test_a_shrine_waits_just_below_the_rockfall() -> void:
	await _past_the_warden()
	var shrine := _piece("SummitShrine") as Shrine
	var seal := _piece("SummitSeal") as Node2D
	if shrine == null or seal == null:
		return
	assert_true(shrine.global_position.x > seal.global_position.x, "on the near side of the rockfall")
	assert_true(shrine.global_position.x - seal.global_position.x < 700.0, "and close to it")
	var ids := {}
	for s in tree.get_nodes_in_group("shrine"):
		if level.is_ancestor_of(s):
			assert_true(not ids.has(s.shrine_id), "shrine id %s is used once" % s.shrine_id)
			ids[s.shrine_id] = true


func test_the_giant_sleeps_until_the_gate_and_locks_you_in() -> void:
	await _past_the_warden()
	await _talk("Corin")
	var giant := _piece("HornedGiant") as Boss
	var gate := _piece("SummitFogGate") as FogGate
	if giant == null or gate == null:
		return
	assert_true(not giant.awake, "asleep")
	level.player.global_position = Vector2(gate.global_position.x + 24.0, gate.global_position.y)
	await step(20)
	gate.enter()
	await step(5)
	assert_true(giant.awake, "walking through the gate wakes him")
	assert_true(level.player.global_position.x < gate.global_position.x, "the knight is inside")
	giant.process_mode = Node.PROCESS_MODE_DISABLED  # only the walls matter here
	Input.action_press("move_right")
	await step(120)
	Input.action_release("move_right")
	assert_true(level.player.global_position.x < gate.global_position.x, "no way back out")
	Input.action_press("move_left")
	for i in 500:
		if i % 40 == 0:
			Input.action_press("jump")
		elif i % 40 == 25:
			Input.action_release("jump")
		await step(1)
	Input.action_release("move_left")
	Input.action_release("jump")
	assert_true(level.player.global_position.y <= gate.global_position.y + 4.0 and level.player.is_inside_tree() and not level.player.machine.is_in(&"Dead"), "and no way out on the far side")
	assert_true(level.bounds.has_point(level.player.global_position), "he is still in the world")


func test_elsbeth_waits_then_goes_home() -> void:
	await _past_the_warden()
	await _talk("Corin")
	var home := level.get_node_or_null("Elsbeth") as Node2D
	assert_true(home == null or not home.visible, "she is not in town yet")
	await _beat("HornedGiant")
	var held := _piece("ElsbethSummit") as Npc
	if held == null:
		return
	level.player.global_position = held.global_position + Vector2(30, 0)
	await step(10)
	held.talk()
	await step(2)
	assert_true(CutsceneDirector.is_playing(tree), "freed, she speaks")
	await _finish_scene()
	await _talk("Corin")
	await _reload()
	assert_true(level.get_node_or_null("ElsbethSummit") == null, "she has left the summit")
	home = _piece("Elsbeth") as Node2D
	var corin := _piece("Corin") as Node2D
	if home and corin:
		assert_true(home.visible and home.global_position.distance_to(corin.global_position) < 120.0, "and stands beside Corin")


func test_the_map_points_to_the_summit_then_to_corin() -> void:
	await _past_the_warden()
	await _talk("Corin")
	var q := _quests()
	assert_true(level.get_node_or_null("Markers/" + q.goal_marker("stolen_wife")) != null, "the first goal is on the map")
	await _beat("HornedGiant")
	var goal := level.get_node_or_null("Markers/" + q.goal_marker("stolen_wife")) as Node2D
	assert_true(goal != null and goal.global_position.distance_to((_piece("Corin") as Node2D).global_position) < 40.0, "then Corin")
