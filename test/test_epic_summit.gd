extends TestCase
## Anchor test for docs/completed/quests-map-summit-epic-20261225.md: the stolen wife, from the rockfall to the reward.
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


func test_the_summit_is_shut_until_corin_asks() -> void:
	await _past_the_warden()
	var q := _quests()
	if q == null:
		return
	assert_true(_piece("SummitSeal") != null, "a rockfall bars the way")
	var below := _piece("Markers/SummitPath") as Node2D
	var arena := _piece("Markers/SummitArena") as Node2D
	if below == null or arena == null:
		return
	# Walk and jump at it for a while: no way past.
	level.player.global_position = below.global_position
	await step(10)
	Input.action_press("move_left")
	for i in 240:
		if i % 40 == 0:
			Input.action_press("jump")
		elif i % 40 == 25:
			Input.action_release("jump")
		await step(1)
	Input.action_release("move_left")
	Input.action_release("jump")
	var gate := _piece("SummitFogGate") as Node2D
	assert_true(gate != null and level.player.global_position.x > gate.global_position.x, "he can't get past it")
	await _talk("Corin")
	assert_true(q.state("stolen_wife") == "active", "Corin gives the quest")
	assert_true(level.get_node_or_null("SummitSeal") == null, "and the way is open")
	await _reload()
	assert_true(level.get_node_or_null("SummitSeal") == null, "for good")


func test_saving_elsbeth_pays_once() -> void:
	await _past_the_warden()
	var q := _quests()
	if q == null:
		return
	await _talk("Corin")
	assert_true(_piece("ElsbethSummit") != null, "Elsbeth is held at the summit")
	await _beat("HornedGiant")
	assert_true("horned_giant" in GameState.defeated_bosses, "the giant is beaten for good")
	assert_true(q.state("stolen_wife") == "active", "Corin must still be told")
	var ashes: int = GameState.ashes
	var rare: int = GameState.rare_shards
	await _talk("Corin")
	assert_true(q.state("stolen_wife") == "done", "telling him finishes the quest")
	assert_true(GameState.ashes == ashes + 500 and GameState.rare_shards == rare + 2, "he pays 500 Ashes and 2 rare shards")
	await _talk("Corin")
	assert_true(GameState.ashes == ashes + 500 and GameState.rare_shards == rare + 2, "only once")
	await _reload()
	assert_true(level.get_node_or_null("HornedGiant") == null, "the giant stays gone")
	var home := _piece("Elsbeth") as Node2D
	assert_true(home != null and home.visible, "and Elsbeth is home")
