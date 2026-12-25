extends TestCase
## Anchor test for docs/completed/quests-map-summit-epic-20261225.md: Garrick's talk at the Pilgrim Gate.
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


func test_the_gate_waits_for_garricks_quest() -> void:
	GameState.defeated_bosses.append("bell_warden")
	await _load()
	var q := _quests()
	var portal := _piece("StagePortal") as Portal
	if q == null or portal == null:
		return
	assert_true(portal.enter() == null, "the gate does nothing before Garrick has spoken")
	await _finish_scene()
	tree.paused = false


func test_garrick_stops_you_once_then_the_gate_warns_and_opens() -> void:
	GameState.defeated_bosses.append("bell_warden")
	await _load()
	var q := _quests()
	var portal := _piece("StagePortal") as Portal
	var stop := _piece("GarrickStop") as Node2D
	if q == null or portal == null or stop == null:
		return
	level.player.global_position = Vector2(stop.global_position.x, portal.global_position.y)
	await step(10)
	assert_true(CutsceneDirector.is_playing(tree), "coming near, Garrick stops you by himself")
	await _finish_scene()
	assert_true(q.state("find_the_king") == "active", "and asks you to find the Lost King")
	await _talk("Corin")
	var ask: ConfirmMenu = portal.enter()
	assert_true(ask != null, "now the gate asks its question")
	if ask:
		assert_true("Stolen Wife" in ask.question, "and names the unfinished quest (%s)" % ask.question)
		ask.choose(true)
		await step(3)
		assert_true(GameState.has_flag("stage1_done"), "you can still go through")
