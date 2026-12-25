extends TestCase
## Anchor test for docs/completed/quests-map-summit-epic-20261225.md: the first quests, from a new game to beaten bosses.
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


func test_the_first_quests_run_from_the_wanderer_to_the_warden() -> void:
	await _load()
	var q := _quests()
	if q == null:
		return
	assert_true(q.state("where_am_i") == "active", "a game past its opening scene has the first quest")
	assert_true(q.followed() == "where_am_i", "and follows it")
	var mark := level.get_node_or_null("OldWanderer/QuestMark") as CanvasItem
	assert_true(mark != null and mark.visible, "the Wanderer has a ! over him")
	await _talk("OldWanderer")
	assert_true(q.state("where_am_i") == "done", "talking to him finishes it")
	assert_true(q.state("silence_the_bell") == "active", "and gives the next")
	assert_true(q.followed() == "silence_the_bell", "which is now followed")
	assert_true(mark != null and not mark.visible, "his ! is gone")
	await _beat("BellWarden")
	assert_true(q.state("silence_the_bell") == "done", "beating the Bell Warden finishes it")
	await _reload()
	assert_true(q.state("silence_the_bell") == "done", "still done after quitting")


func test_a_boss_beaten_early_never_blocks_its_quest() -> void:
	await _load()
	var q := _quests()
	if q == null:
		return
	await _beat("Hellcat")
	assert_true(q.state("beast_below") != "active", "no quest is left open for a dead boss")
	await _talk("ElderTobin")
	assert_true(q.state("beast_below") == "done", "the Elder counts it as done")
	assert_true(not "beast_below" in q.active(), "it is not in the open list")
	assert_true("beast_below" in q.finished(), "it is in the finished list")


func test_a_save_from_before_quests_loads() -> void:
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 2, "ashes": 70, "level": 3,
			"flags": {"intro_seen": true, "met_wanderer": true}, "defeated_bosses": ["bell_warden"]}))
	f.close()
	GameState.reset()
	GameState.load_game()
	await _load()
	var q := _quests()
	if q == null:
		return
	assert_true(GameState.ashes == 70 and GameState.level == 3, "nothing is lost")
	assert_true(q.state("where_am_i") == "done", "already met the Wanderer")
	assert_true(q.state("silence_the_bell") == "done", "already beat the Warden")
