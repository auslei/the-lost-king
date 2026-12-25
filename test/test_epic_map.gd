extends TestCase
## Anchor test for docs/completed/quests-map-summit-epic-20261225.md: the map screen, explored places and the quest goal.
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


func test_the_map_opens_pauses_and_closes() -> void:
	await _load()
	await _tap_map()
	var map := _map()
	assert_true(map != null and tree.paused, "the button opens the map and the game waits")
	if map == null:
		return
	assert_true(not map.showing_log(), "it opens on the map page")
	await _tap_map()
	assert_true(_map() == null and not tree.paused, "the same button closes it")


func test_places_are_dark_until_visited_and_stay_known() -> void:
	await _load()
	var here := level.player.global_position
	var peak: Vector2 = (level.get_node("Markers/Peak") as Node2D).global_position
	await step(30)
	await _tap_map()
	var map := _map()
	assert_true(map != null, "the map opens")
	if map == null:
		return
	assert_true(map.is_seen(here), "where you stand is known")
	assert_true(not map.is_seen(peak), "the peak is still dark")
	await _tap_map()
	await _reload()
	level.player.global_position = Vector2(2688, 352)  # the catacombs' shrine
	await step(30)
	await _tap_map()
	map = _map()
	if map:
		assert_true(map.is_seen(here), "the start is still known after quitting")
		assert_true(map.is_seen(Vector2(2688, 352)), "and so is the new place")


func test_the_goal_is_the_followed_quest() -> void:
	await _load()
	var q := _quests()
	if q == null:
		return
	await _tap_map()
	var map := _map()
	assert_true(map != null, "the map opens")
	if map == null:
		return
	var wanderer := (_piece("OldWanderer") as Node2D).global_position
	assert_true(map.goal_position().distance_to(wanderer) < 80.0, "first it points at the Wanderer")
	await _tap_map()
	await _talk("OldWanderer")
	await _tap_map()
	map = _map()
	if map:
		var warden := (_piece("BellWarden") as Node2D).global_position
		assert_true(map.goal_position().distance_to(warden) < 500.0, "then at the Bell Warden's yard")
