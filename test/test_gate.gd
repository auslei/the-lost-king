extends TestCase
## Acceptance tests for docs/completed/quests-map-summit-epic-20261225.md: feature 4, Garrick at the Pilgrim Gate.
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


func _at_the_gate_level() -> void:
	GameState.set_flag("met_wanderer")
	GameState.defeated_bosses.append("bell_warden")
	await _load()


## Walks east from Bram until a scene starts or the time is up. True if a scene started.
func _walk_to_the_gate() -> bool:
	level.player.global_position = Vector2(5150, 0)
	await step(10)
	Input.action_press("move_right")
	for i in 400:
		await step(1)
		if CutsceneDirector.is_playing(tree):
			break
	Input.action_release("move_right")
	return CutsceneDirector.is_playing(tree)


func test_he_stops_you_on_the_way_and_only_once() -> void:
	await _at_the_gate_level()
	assert_true(await _walk_to_the_gate(), "walking up, Garrick stops you")
	assert_true(level.player.global_position.x < (_piece("StagePortal") as Node2D).global_position.x, "before you reach the gate")
	await _finish_scene()
	await step(5)
	assert_true(not await _walk_to_the_gate(), "the second time you walk past freely")
	await _reload()
	assert_true(not await _walk_to_the_gate(), "also after quitting")


func test_a_jump_over_him_does_not_open_the_gate() -> void:
	await _at_the_gate_level()
	var portal := _piece("StagePortal") as Portal
	level.player.global_position = portal.global_position + Vector2(0, -60)  # from the roofs
	await step(20)
	await _finish_scene()  # his talk may start by itself here: that is fine
	if _quests().state("find_the_king") != "active":
		assert_true(portal.enter() == null, "no question before he has spoken")
		await step(3)
		await _finish_scene()
	assert_true(_quests().state("find_the_king") == "active", "trying the gate makes him speak")
	await step(5)
	var ask: ConfirmMenu = portal.enter()
	assert_true(ask != null, "and then it works")
	if ask:
		ask.choose(false)
		await step(5)


func test_someone_who_met_him_before_still_gets_the_quest() -> void:
	GameState.set_flag("met_garrick")  # a save from before quests
	await _at_the_gate_level()
	assert_true(await _walk_to_the_gate(), "he stops you")
	await _finish_scene()
	assert_true(_quests().state("find_the_king") == "active", "and asks")


func test_talking_to_him_yourself_counts_too() -> void:
	await _at_the_gate_level()
	await _talk("Garrick")
	assert_true(_quests().state("find_the_king") == "active", "the quest is given")
	assert_true(not await _walk_to_the_gate(), "and he doesn't stop you again")


func test_the_gate_names_only_what_is_unfinished() -> void:
	await _at_the_gate_level()
	await _talk("Garrick")
	var portal := _piece("StagePortal") as Portal
	var ask: ConfirmMenu = portal.enter()
	assert_true(ask != null and not "unfinished" in ask.question.to_lower(), "nothing open, no warning (%s)" % (ask.question if ask else ""))
	if ask:
		ask.choose(false)
		await step(5)
	await _talk("ElderTobin")
	ask = portal.enter()
	assert_true(ask != null and "The Beast Below" in ask.question and "unfinished" in ask.question.to_lower(), "an open quest is named (%s)" % (ask.question if ask else ""))
	assert_true(ask != null and not "Find the Lost King" in ask.question, "his own quest isn't: it goes on beyond the gate")
	assert_true(ask != null and not "Silence the Bell" in ask.question, "nor a finished one")
	if ask:
		ask.choose(false)
		await step(5)


func test_the_map_points_to_the_gate() -> void:
	await _at_the_gate_level()
	await _talk("Garrick")
	var goal := level.get_node_or_null("Markers/" + _quests().goal_marker("find_the_king")) as Node2D
	assert_true(goal != null and goal.global_position.distance_to((_piece("StagePortal") as Node2D).global_position) < 40.0, "the quest leads to the Pilgrim Gate")
