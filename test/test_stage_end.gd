extends TestCase
## Acceptance tests for docs/completed/stage-end-20261223.md: a portal at the east end of the
## village, a villager beside it, a yes/no question, and the "coming soon" end screen.
## (Only the Orchestrator changes this file, with the plan.)

const CEMETERY := "res://scenes/levels/cemetery.tscn"

var level: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")
	GameState.defeated_bosses.append("bell_warden")
	GameState.set_flag("quest:find_the_king")  # Garrick has already stopped you: the gate may be used (see test_gate.gd)
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)
	level.player.hurtbox.invincible = true


func after_each() -> void:
	tree.paused = false
	Input.action_release("interact")
	for c in tree.get_nodes_in_group("cutscene"):
		c.queue_free()
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(1)


func _end_screen() -> EndScreen:
	for c in level.get_children():
		if c is EndScreen:
			return c
	return null


func _at_the_portal() -> Portal:
	var portal := level.get_node_or_null("StagePortal") as Portal
	assert_true(portal != null, "the level has a portal called StagePortal")
	if portal:
		level.player.global_position = portal.global_position
		level.player.velocity = Vector2.ZERO
		await step(20)
	return portal


func test_a_portal_and_a_villager_stand_at_the_east_end() -> void:
	var portal := level.get_node_or_null("StagePortal") as Portal
	var keeper := level.get_node_or_null("Garrick") as Npc
	assert_true(portal != null and keeper != null, "the Cemetery has a StagePortal and a villager, Garrick")
	if portal == null or keeper == null:
		return
	assert_true(portal.global_position.x > level.get_node("Bram").global_position.x, "the portal is past the last villager of the street")
	assert_true(portal.global_position.x > level.bounds.end.x - 300.0, "and close to the east end of the map")
	assert_near(portal.global_position.y, 0.0, 1.0, "it stands on the street")
	assert_true(absf(keeper.global_position.x - portal.global_position.x) <= 100.0, "the villager stands by it")
	level.player.global_position = portal.global_position
	await step(20)
	assert_true(level.player.is_on_floor(), "the knight can stand at the portal")


func test_the_villager_talks_about_the_gate_once() -> void:
	var keeper := level.get_node_or_null("Garrick") as Npc
	assert_true(keeper != null, "Garrick is there")
	if keeper == null:
		return
	level.player.global_position = keeper.global_position + Vector2(-30, 0)
	await step(10)
	keeper.talk()
	for i in 600:
		await step(1)
		var d := tree.get_first_node_in_group("cutscene") as CutsceneDirector
		if d == null:
			break
		if d.box():
			d.box().press()
	assert_true(GameState.has_flag("met_garrick"), "the first talk is remembered")
	await step(5)
	# A second talk is one short line, not the whole story again.
	keeper.talk()
	await step(5)
	var again := tree.get_first_node_in_group("cutscene") as CutsceneDirector
	assert_true(again != null and again.box() != null, "he answers a second time")
	if again and again.box():
		assert_true(again.box().line_text() == StoryText.GARRICK_REPEAT[1], "with his short line (%s)" % again.box().line_text())


func test_back_means_no() -> void:
	var portal := await _at_the_portal()
	if portal == null:
		return
	var ask := portal.enter()
	await step(2)
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	Input.parse_input_event(back)
	await step(2)
	back = back.duplicate()
	back.pressed = false  # let go again: the menu waits for that before it un-pauses
	Input.parse_input_event(back)
	await step(5)
	assert_true(not is_instance_valid(ask) or not ask.visible, "Back closes the question")
	assert_true(not tree.paused, "the game goes on")
	assert_true(_end_screen() == null and not GameState.has_flag("stage1_done"), "and nothing has ended")


func test_the_portal_asks_first_and_no_changes_nothing() -> void:
	var portal := await _at_the_portal()
	if portal == null:
		return
	Input.action_press("interact")
	await step(3)
	Input.action_release("interact")
	var ask: ConfirmMenu = null
	for c in level.get_children():
		if c is ConfirmMenu:
			ask = c
	assert_true(ask != null, "pressing interact at the portal asks a question")
	if ask == null:
		return
	assert_true(tree.paused, "the game waits while it asks")
	assert_true(ask.button_texts().size() == 2, "two answers (%s)" % [ask.button_texts()])
	assert_true(_end_screen() == null, "nothing has ended yet")
	ask.choose(false)
	await step(5)
	assert_true(not tree.paused, "after No the game goes on")
	assert_true(_end_screen() == null, "no end screen")
	assert_true(not GameState.has_flag("stage1_done"), "and the stage is not marked done")
	assert_true(level.player.machine.is_in(&"Move"), "the knight can move again")


func test_yes_ends_the_stage_with_a_coming_soon_screen() -> void:
	var portal := await _at_the_portal()
	if portal == null:
		return
	var ask := portal.enter()
	await step(2)
	ask.choose(true)
	await step(5)
	var screen := _end_screen()
	assert_true(screen != null, "Yes shows the end screen")
	if screen == null:
		return
	var words := " ".join(screen.texts()).to_lower()
	assert_true("stage 1" in words, "it says the stage is done (%s)" % words)
	assert_true("coming soon" in words, "it says more is coming soon")
	assert_true("demo" in words and "thank" in words, "and thanks the player for playing the demo")
	assert_true(GameState.has_flag("stage1_done"), "the stage is marked done")
