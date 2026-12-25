extends TestCase
## Acceptance tests for docs/completed/quests-map-summit-epic-20261225.md: feature 1, the quest log, banner and markers.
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


const LOG := "res://scenes/ui/quest_log.gd"


func _log() -> Control:
	var there := ResourceLoader.exists(LOG)
	assert_true(there, "scenes/ui/quest_log.gd exists")
	if not there:
		return null
	var page: Control = load(LOG).new()
	level.hud.add_child(page)
	await step(2)
	return page


func test_someone_you_already_met_can_still_give_a_new_quest() -> void:
	GameState.set_flag("met_wanderer")
	GameState.set_flag("met_elder")  # a save from before quests: his long talk is over
	await _load()
	var q := _quests()
	if q == null:
		return
	var mark := level.get_node_or_null("ElderTobin/QuestMark") as CanvasItem
	assert_true(mark != null and mark.visible, "the Elder has a !")
	await _talk("ElderTobin")
	assert_true(q.state("beast_below") == "active", "and gives his quest")
	assert_true(mark != null and not mark.visible, "his ! goes away")


func test_villagers_without_a_quest_have_no_mark() -> void:
	await _load()
	for name in ["Mara", "Bram"]:
		var mark := level.get_node_or_null(name + "/QuestMark") as CanvasItem
		assert_true(mark == null or not mark.visible, "%s has no !" % name)


func test_the_banner_tells_of_new_and_finished_quests() -> void:
	await _load()
	var q := _quests()
	if q == null:
		return
	await _talk("OldWanderer")
	assert_true(level.hud.banner.visible and "Silence the Bell" in level.hud.banner.text, "new quest banner (%s)" % level.hud.banner.text)
	await _beat("BellWarden")
	assert_true("Silence the Bell" in level.hud.banner.text and "done" in level.hud.banner.text.to_lower(), "quest done banner (%s)" % level.hud.banner.text)


func test_the_log_lists_open_quests_first_and_choosing_one_follows_it() -> void:
	await _load()
	var q := _quests()
	if q == null:
		return
	await _talk("OldWanderer")
	await _talk("ElderTobin")
	var page := await _log()
	if page == null:
		return
	var ids: Array = page.entries()
	assert_true(ids.size() == 3 and ids[2] == "where_am_i", "two open quests, then the finished one (%s)" % [ids])
	page.choose("silence_the_bell")
	assert_true(q.followed() == "silence_the_bell", "choosing a quest follows it")
	page.choose("beast_below")
	assert_true(q.followed() == "beast_below", "and another")
	page.choose("where_am_i")
	assert_true(q.followed() == "beast_below", "a finished quest can't be followed")
	assert_true(q.step_text("beast_below") != "", "an open quest says what to do next")
	await _reload()
	assert_true(q.followed() == "beast_below", "the choice survives quitting")


func test_finishing_the_followed_quest_moves_on_to_another() -> void:
	await _load()
	var q := _quests()
	if q == null:
		return
	await _talk("OldWanderer")
	await _talk("ElderTobin")
	q.follow("silence_the_bell")
	await _beat("BellWarden")
	assert_true(q.followed() == "beast_below", "the other open quest is followed now")


func test_a_new_game_forgets_the_quests() -> void:
	await _load()
	var q := _quests()
	if q == null:
		return
	await _talk("OldWanderer")
	GameState.reset()
	assert_true(q.state("silence_the_bell") == "unknown" and q.followed() == "", "a reset game has no quests")


func test_a_damaged_save_does_not_crash() -> void:
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 2, "followed_quest": 7, "flags": {"intro_seen": true}}))
	f.close()
	GameState.load_game()
	await _load()
	var q := _quests()
	if q:
		assert_true(q.followed() == "where_am_i", "a nonsense followed quest falls back to the open one")
