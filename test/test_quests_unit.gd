extends TestCase
## Quests: the branches that test_quests.gd and test_epic_quests.gd don't cover.

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const SCYTHE := "res://data/weapons/hellfang_scythe.tres"

var level: Level


func after_each() -> void:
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


## Talks to somebody until the scene is over. Returns every line that was said.
func _talk(who: String) -> Array[String]:
	var said: Array[String] = []
	var npc: Npc = level.get_node(who)
	level.player.global_position = npc.global_position + Vector2(-30, 0)
	await step(10)
	npc.talk()
	for i in 900:
		await step(1)
		var d := tree.get_first_node_in_group("cutscene") as CutsceneDirector
		if d == null:
			break
		if d.box():
			if not d.box().line_text() in said:
				said.append(d.box().line_text())
			d.box().press()
	assert_true(not CutsceneDirector.is_playing(tree), "%s: the scene ends" % who)
	await step(3)
	return said


func _write_save(data: Dictionary) -> void:
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


# ---------- Data ----------

func test_every_quest_file_is_complete() -> void:
	var ids := Quests.ALL.map(func(q): return q.id)
	assert_true(ids == ["where_am_i", "silence_the_bell", "beast_below", "stolen_wife", "find_the_king"], "all five (%s)" % [ids])
	for q in Quests.ALL:
		assert_true(q.title != "" and not q.steps.is_empty(), "%s has a title and steps" % q.id)
		for s in q.steps:
			assert_true(s.text != "" and s.marker != "", "%s: each step has a text and a marker" % q.id)


func test_goals_of_the_quests_on_offer_exist_in_the_level() -> void:
	await _load()
	for pair in [["where_am_i", "OldWanderer"], ["silence_the_bell", "BellWarden"], ["beast_below", "Hellcat"]]:
		Quests.give(pair[0])
		var marker := level.get_node_or_null("Markers/" + Quests.goal_marker(pair[0])) as Marker2D
		assert_true(marker != null, "%s has its marker" % pair[0])
		if marker:
			assert_near(marker.global_position.distance_to(level.get_node(pair[1]).global_position), 0.0, 60.0, "%s points at %s" % pair)


# ---------- State ----------

func test_an_unknown_quest_is_harmless() -> void:
	Quests.give("nonsense")
	Quests.follow("nonsense")
	assert_true(Quests.state("nonsense") == "unknown" and Quests.followed() == "", "nothing happens")
	assert_true(Quests.step_text("nonsense") == "" and Quests.goal_marker("nonsense") == "", "no text, no goal")
	assert_true(not Quests.is_waiting("") and not Quests.is_owed_thanks(""), "an Npc without a quest offers nothing")
	assert_true(not FileAccess.file_exists(GameState.save_path), "and nothing is saved")


func test_a_quest_with_two_steps_moves_on_and_ends() -> void:
	Quests.give("stolen_wife")
	assert_true(Quests.goal_marker("stolen_wife") == "SummitArena", "first the summit")
	var first := Quests.step_text("stolen_wife")
	GameState.defeated_bosses.append("horned_giant")
	assert_true(Quests.state("stolen_wife") == "active", "beating the giant is not the end")
	assert_true(Quests.goal_marker("stolen_wife") == "Corin" and Quests.step_text("stolen_wife") != first, "then back to Corin")
	GameState.set_flag("told_corin")
	assert_true(Quests.state("stolen_wife") == "done" and Quests.step_text("stolen_wife") == "", "told: done")


func test_the_kings_quest_stays_open() -> void:
	Quests.give("find_the_king")
	assert_true(Quests.state("find_the_king") == "active" and not Quests.is_owed_thanks("find_the_king"), "no step finishes it")


func test_giving_twice_or_after_the_end_changes_nothing() -> void:
	Quests.give("silence_the_bell")
	Quests.give("beast_below")
	Quests.give("silence_the_bell")
	assert_true(Quests.followed() == "beast_below", "a second give doesn't follow it again")
	GameState.defeated_bosses.append("bell_warden")
	Quests.give("silence_the_bell")
	Quests.follow("silence_the_bell")
	assert_true(Quests.state("silence_the_bell") == "done" and Quests.followed() == "beast_below", "done stays done")


func test_giving_and_following_are_saved() -> void:
	Quests.give("silence_the_bell")
	Quests.give("beast_below")
	Quests.follow("silence_the_bell")
	GameState.reset()
	GameState.load_game()
	assert_true(Quests.active() == ["silence_the_bell", "beast_below"], "both open after loading")
	assert_true(Quests.followed() == "silence_the_bell", "and the chosen one is followed")


func test_bad_followed_quests_in_a_save() -> void:
	for bad in [7, null, ["beast_below"], {"a": 1}, "nonsense", "beast_below"]:  # the last: not given yet
		_write_save({"version": 2, "followed_quest": bad, "flags": {"intro_seen": true}})
		GameState.followed_quest = "silence_the_bell"
		assert_true(GameState.load_game(), "loads")
		assert_true(Quests.followed() == "where_am_i", "%s falls back to the open quest" % [bad])


# ---------- Givers ----------

func test_the_wanderer_thanks_you_for_a_warden_beaten_early() -> void:
	GameState.defeated_bosses.append("bell_warden")
	await _load()
	assert_true(not level.get_node("OldWanderer/QuestMark").visible, "no ! when there is nothing left to do")
	assert_true(Quests.state("silence_the_bell") == "unknown", "not given yet")
	var said := await _talk("OldWanderer")
	assert_true(StoryText.WANDERER_FIRST[0][1] in said, "his first talk still plays")
	assert_true(StoryText.QUEST_THANKS["silence_the_bell"][0][1] in said, "then he thanks you")
	assert_true(not StoryText.QUEST_OFFER["silence_the_bell"][0][1] in said, "and doesn't ask")
	assert_true(Quests.state("silence_the_bell") == "done" and Quests.active().is_empty(), "recorded as done")
	said = await _talk("OldWanderer")
	assert_true(said == [StoryText.WANDERER_REPEAT[1]], "thanks only once")


func test_the_elder_thanks_you_in_an_old_save_too() -> void:
	GameState.set_flag("met_elder")
	GameState.defeated_bosses.append("hellcat")
	await _load()
	assert_true(Quests.state("beast_below") == "done", "met and beaten: already done")
	assert_true(await _talk("ElderTobin") == [StoryText.QUEST_THANKS["beast_below"][0][1]], "one thank-you, no first talk")
	assert_true(await _talk("ElderTobin") == [StoryText.ELDER_REPEAT[1]], "then his usual line")


func test_a_first_talk_flows_into_the_quest_and_someone_met_only_asks() -> void:
	await _load()
	var said := await _talk("ElderTobin")
	assert_true(said[0] == StoryText.ELDER_FIRST[0][1] and said[-1] == StoryText.QUEST_OFFER["beast_below"][-1][1], "one conversation, quest last")
	GameState.set_flag("met_wanderer")  # met before quests existed
	said = await _talk("OldWanderer")
	assert_true(said[0] == StoryText.QUEST_OFFER["silence_the_bell"][0][1], "only the request")
	assert_true(Quests.state("silence_the_bell") == "active", "given")


func test_the_mark_clears_the_prompt_and_garrick_has_none() -> void:
	await _load()
	assert_true(level.get_node_or_null("Garrick/QuestMark") == null, "Garrick offers nothing yet")
	for who in ["OldWanderer", "ElderTobin"]:
		var npc: Npc = level.get_node(who)
		assert_true(npc.get_node("QuestMark").position.y < npc.prompt.position.y, "%s: the ! is above the prompt" % who)


# ---------- Banner ----------

func test_a_boss_that_drops_a_weapon_shows_both_messages() -> void:
	Quests.give("beast_below")
	await _load()
	assert_true(not level.hud.banner.visible, "loading a game announces nothing")
	var cat: Boss = level.get_node("Hellcat")
	cat.wake()
	await step(2)
	cat.die()
	await step(5)
	assert_true(SCYTHE in GameState.found_weapons, "the scythe is his")
	var text := level.hud.banner.text
	assert_true("Hellfang Scythe found" in text and "Quest done: The Beast Below" in text, "both are shown (%s)" % text)


func test_the_opening_scene_announces_the_first_quest() -> void:
	await _load()
	level.hud.queue_free()
	GameState.reset()
	var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	level.add_child(hud)
	await step(1)
	GameState.set_flag("intro_seen")
	await step(2)
	assert_true(hud.banner.visible and hud.banner.text == "New quest: Where am I?", "banner (%s)" % hud.banner.text)


# ---------- Quest log ----------

func test_the_log_marks_the_followed_quest_and_keeps_the_selection() -> void:
	await _load()
	Quests.give("silence_the_bell")
	var page := QuestLog.new()
	level.hud.add_child(page)
	await step(2)
	var bell: Button = page._buttons["silence_the_bell"]
	var first: Button = page._buttons["where_am_i"]
	assert_true("following" in bell.text and not "following" in first.text, "only the followed one is marked")
	assert_true(Quests.step_text("silence_the_bell") in bell.text and "Silence the Bell" in bell.text, "title and next step")
	assert_near(bell.get_global_rect().get_center().x, page.get_viewport_rect().size.x / 2.0, 2.0, "the page sits mid-screen")
	assert_true(bell.has_focus(), "it is selected, so keys and pad work")
	first.grab_focus()
	first.pressed.emit()
	assert_true("following" in first.text and not "following" in bell.text, "pressing another moves the mark")
	assert_true(first.has_focus(), "and the selection stays")


func test_an_empty_log_opens() -> void:
	var page := QuestLog.new()
	tree.root.add_child(page)
	await step(2)
	assert_true(page.entries().is_empty(), "no quests, no errors")
	page.free()
