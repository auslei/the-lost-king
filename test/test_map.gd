extends TestCase
## Acceptance tests for docs/completed/quests-map-summit-epic-20261225.md: feature 2, the map screen.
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


func _tap_map() -> void:
	assert_true(InputMap.has_action("open_map"), "there is an open_map action")
	if not InputMap.has_action("open_map"):
		return
	var e := InputEventAction.new()
	e.action = "open_map"
	e.pressed = true
	Input.parse_input_event(e)
	await step(3)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await step(5)


func _map() -> Node:
	return tree.get_first_node_in_group("map_screen")


func _tap(action: String) -> void:
	assert_true(InputMap.has_action(action), "there is a %s action" % action)
	if not InputMap.has_action(action):
		return
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await step(4)


func _open() -> Node:
	await _tap_map()
	var map := _map()
	assert_true(map != null, "the map opens")
	return map


func test_back_closes_the_map() -> void:
	await _load()
	if await _open() == null:
		return
	await _tap("ui_cancel")
	assert_true(_map() == null and not tree.paused, "Esc / B closes it and the game goes on")
	assert_true(level.player.machine.is_in(&"Move"), "the knight does nothing by accident")


func test_page_button_switches_to_the_quest_log_and_back() -> void:
	await _load()
	var map := await _open()
	if map == null:
		return
	await _tap("map_page")
	assert_true(map.showing_log(), "the quest log is shown")
	await _tap("map_page")
	assert_true(not map.showing_log(), "and the map again")


func test_it_does_not_open_during_a_talk_a_menu_or_death() -> void:
	await _load()
	(level.get_node("Mara") as Npc).talk()
	await step(5)
	await _tap_map()
	assert_true(_map() == null, "not during a talk")
	await _finish_scene()
	await step(3)
	var ask := ConfirmMenu.open(level, "Sure?")
	await step(3)
	await _tap_map()
	assert_true(_map() == null, "not over a menu")
	ask.choose(false)
	await step(5)
	assert_true(not tree.paused, "the menu closed as usual")
	level.player.die()
	await step(3)
	await _tap_map()
	assert_true(_map() == null, "not when dead")


func test_it_opens_on_the_knight_and_scrolls() -> void:
	await _load()
	level.player.global_position = Vector2(2688, 352)
	await step(20)
	var map := await _open()
	if map == null:
		return
	var middle: Vector2 = map.view_center()
	assert_true(absf(middle.x - 2688.0) < 40.0, "opens centred on the knight (x %d)" % middle.x)
	Input.action_press("ui_right")
	await step(30)
	Input.action_release("ui_right")
	assert_true(map.view_center().x > middle.x + 50.0, "holding right scrolls the view")
	Input.action_press("ui_right")
	await step(600)
	Input.action_release("ui_right")
	assert_true(level.bounds.has_point(map.view_center()), "it stops at the edge of the world")


func test_a_goal_outside_the_view_gets_an_arrow() -> void:
	await _load()  # the first goal, the Wanderer, is right by the start
	var map := await _open()
	if map == null:
		return
	assert_true(not map.goal_is_off_view(), "a goal in view has no arrow")
	Input.action_press("ui_right")
	await step(600)
	Input.action_release("ui_right")
	assert_true(map.goal_is_off_view(), "scrolled far away, an arrow points to it")


func test_shrines_show_only_where_you_have_been() -> void:
	await _load()
	await step(20)
	var map := await _open()
	if map == null:
		return
	assert_true("cemetery_gate" in map.shown_shrines(), "the first shrine is shown (%s)" % [map.shown_shrines()])
	assert_true(not "catacombs" in map.shown_shrines(), "a far one is not")
	await _tap_map()
	level.player.global_position = Vector2(2688, 352)
	await step(30)
	map = await _open()
	if map:
		assert_true("catacombs" in map.shown_shrines(), "until you have been there")


func test_a_damaged_save_leaves_the_map_working() -> void:
	for junk in [7, "x", [1, 2], {"res://scenes/levels/cemetery.tscn": 5}, {"res://scenes/levels/cemetery.tscn": ["a", 3, null, "1e9,z"]}]:
		var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
		f.store_string(JSON.stringify({"version": 2, "explored": junk, "flags": {"intro_seen": true}}))
		f.close()
		GameState.reset()
		GameState.load_game()
		await _load()
		await step(10)
		var map := await _open()
		if map:
			assert_true(map.is_seen(level.player.global_position), "exploring still works after %s" % [junk])
			await _tap_map()
		level.queue_free()
		await step(2)
