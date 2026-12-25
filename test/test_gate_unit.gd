extends TestCase
## Garrick at the gate: the branches that test_gate.gd and test_epic_gate.gd don't cover.

const CEMETERY := "res://scenes/levels/cemetery.tscn"

var level: Level
var portal: Portal
var stop: TriggerZone


func before_each() -> void:
	GameState.set_flag("intro_seen")
	GameState.set_flag("met_wanderer")
	GameState.defeated_bosses.append("bell_warden")
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)
	level.player.hurtbox.invincible = true
	portal = level.get_node("StagePortal")
	stop = level.get_node("GarrickStop")


func after_each() -> void:
	tree.paused = false
	for c in tree.get_nodes_in_group("cutscene"):
		c.queue_free()
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(2)


## Presses through the scene. Returns every line that was said.
func _finish_scene() -> Array[String]:
	var said: Array[String] = []
	for i in 900:
		var d := tree.get_first_node_in_group("cutscene") as CutsceneDirector
		if d == null:
			return said
		if d.box():
			if not d.box().line_text() in said:
				said.append(d.box().line_text())
			d.box().press()
		await step(1)
	assert_true(false, "the scene ends")
	return said


func _stand_at(x: float) -> void:
	level.player.global_position = Vector2(x, 0)
	level.player.velocity = Vector2.ZERO
	await step(15)


func test_garrick_wears_the_mark_until_he_has_asked() -> void:
	var mark: QuestMark = level.get_node("Garrick/QuestMark")
	assert_true(mark.visible, "a ! before")
	Quests.give("find_the_king")
	assert_true(not mark.visible, "none after")


func test_he_stops_you_beside_him_and_says_both_talks() -> void:
	await _stand_at(stop.global_position.x)
	assert_true(CutsceneDirector.is_playing(tree), "he speaks")
	var said := await _finish_scene()
	assert_true(StoryText.GARRICK_FIRST[0][1] in said, "his first talk")
	assert_true(StoryText.QUEST_OFFER["find_the_king"][0][1] in said, "then the request")
	var garrick: Npc = level.get_node("Garrick")
	assert_near(level.player.global_position.x, garrick.global_position.x - garrick.talk_distance, 6.0, "the knight stands on the street side of him")
	assert_true(level.player.is_on_floor(), "on the ground")


func test_he_waits_for_a_roll_to_end() -> void:
	var p := level.player
	await _stand_at(stop.global_position.x - p.roll_speed * p.roll_time)  # the roll ends in the zone
	assert_true(not CutsceneDirector.is_playing(tree), "nothing yet, down the street")
	p.update_facing(1.0)
	p.machine.change_to(&"Roll")
	var rolled_in := false
	for i in 60:
		await step(1)
		if CutsceneDirector.is_playing(tree):
			break
		rolled_in = rolled_in or (p.machine.is_in(&"Roll") and p in stop.get_overlapping_bodies())
	assert_true(rolled_in, "he rolled into the zone, and nothing happened")
	assert_true(CutsceneDirector.is_playing(tree), "but right after the roll Garrick speaks")
	await _finish_scene()


func test_rolling_past_him_does_not_get_you_out_of_it() -> void:
	var p := level.player
	for start: float in [5300.0, 5320.0, 5340.0, 5360.0]:
		GameState.flags.erase("quest:find_the_king")
		await _stand_at(5200.0)
		level.player.global_position.x = start
		p.update_facing(1.0)
		p.machine.change_to(&"Roll")
		for i in 60:
			await step(1)
			if CutsceneDirector.is_playing(tree):
				break
		assert_true(CutsceneDirector.is_playing(tree), "a roll from x %d still ends in his talk" % start)
		await _finish_scene()
		await step(3)


func test_he_waits_for_a_jump_to_land() -> void:
	level.player.global_position = Vector2(stop.global_position.x, -45)
	level.player.velocity = Vector2.ZERO
	var in_the_air := false
	for i in 60:
		await step(1)
		if CutsceneDirector.is_playing(tree):
			break
		in_the_air = in_the_air or (level.player in stop.get_overlapping_bodies() and not level.player.is_on_floor())
	assert_true(in_the_air, "he was in the zone in the air, and nothing happened")
	assert_true(CutsceneDirector.is_playing(tree) and level.player.is_on_floor(), "he speaks once the knight has landed")
	await _finish_scene()


func test_a_zone_with_neither_scene_nor_speaker_is_quiet() -> void:
	stop.speaker = null
	await _stand_at(stop.global_position.x)
	assert_true(not CutsceneDirector.is_playing(tree), "nothing happens")


func test_a_gate_without_a_keeper_always_works() -> void:
	portal.keeper = null
	var ask := portal.enter()
	assert_true(ask != null and ask.question == StoryText.PORTAL_QUESTION, "it asks at once")
	assert_true(not CutsceneDirector.is_playing(tree), "and nobody speaks")


func test_the_locked_gate_makes_him_speak_from_the_gate() -> void:
	stop.speaker = null  # only the gate itself is tested here
	await _stand_at(portal.global_position.x)
	Input.action_press("interact")
	await step(3)
	Input.action_release("interact")
	assert_true(CutsceneDirector.is_playing(tree) and not tree.paused, "pressing interact starts his talk, not the question")
	await _finish_scene()
	assert_true(Quests.state("find_the_king") == "active", "the quest is given")
	assert_true(level.player.global_position.x < portal.global_position.x, "the knight is not walked past the gate")


func test_nothing_open_asks_exactly_the_usual_question() -> void:
	Quests.give("find_the_king")
	assert_true(portal.enter().question == StoryText.PORTAL_QUESTION, "no extra words")


func test_three_open_quests_fit_the_screen() -> void:
	GameState.defeated_bosses.erase("bell_warden")
	for id in ["silence_the_bell", "beast_below", "stolen_wife", "find_the_king"]:
		Quests.give(id)
	var ask := portal.enter()
	for title in ["Silence the Bell", "The Beast Below", "The Stolen Wife"]:
		assert_true(title in ask.question, "%s is named" % title)
	await tree.process_frame
	await tree.process_frame
	var panel: Control = ask.find_children("*", "PanelContainer", true, false)[0]
	# (Only the size: without a window the screen is taller than 270 px, and the menu is centred in it.)
	assert_true(panel.size.x <= 480.0 and panel.size.y <= 270.0, "the menu fits in 480 x 270 (%s)" % panel.size)
