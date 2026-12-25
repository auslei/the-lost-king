extends TestCase
## The summit and The Stolen Wife: the branches that test_summit.gd and test_epic_summit.gd
## don't cover (the rockfall, quitting between the steps, who can be talked to when).

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const ACTIONS := ["move_left", "move_right", "jump", "dodge", "weapon_skill", "interact"]

var level: Level


func after_each() -> void:
	tree.paused = false
	for a in ACTIONS:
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


## Quit without saving first: only what the game itself saved comes back.
func _quit_and_return() -> void:
	level.queue_free()
	await step(2)
	GameState.reset()
	GameState.load_game()
	await _load()


## Talks until the scene is over. Returns every line that was said.
func _talk(who: String) -> Array[String]:
	var npc: Npc = level.get_node(who)
	level.player.global_position = npc.global_position + Vector2(-30, 0)
	await step(10)
	npc.talk()
	return await _listen()


func _listen() -> Array[String]:
	var said: Array[String] = []
	for i in 900:
		await step(1)
		var d := tree.get_first_node_in_group("cutscene") as CutsceneDirector
		if d == null:
			break
		if d.box() and d.box().visible:
			if not d.box().line_text() in said:
				said.append(d.box().line_text())
			d.box().press()
	assert_true(not CutsceneDirector.is_playing(tree), "the scene ends")
	await step(3)
	return said


func _beat_the_giant() -> void:
	var giant: Boss = level.get_node("HornedGiant")
	giant.wake()
	await step(2)
	giant.die()
	await step(5)


func _stand_at(marker: String) -> void:
	level.player.global_position = (level.get_node("Markers/" + marker) as Node2D).global_position
	level.player.velocity = Vector2.ZERO


# ---------- The rockfall ----------

func test_no_move_gets_past_the_rockfall() -> void:
	GameState.set_flag("rockfall_hint")  # he doesn't stop to talk
	await _load()
	for e in level.get_children():
		if e is Enemy and not e is Boss:
			e.queue_free()
	var player := level.player
	var edge := (level.get_node("SummitSeal") as Rockfall).global_position.x + 80.0
	for move in ["dodge", "weapon_skill"]:
		for in_the_air in [false, true]:
			_stand_at("SummitPath")
			await step(10)
			player.focus.gain(player.focus.max_focus)
			player.stamina.current = player.stamina.max_stamina
			Input.action_press("move_left")
			await step(5)
			if in_the_air:
				Input.action_press("jump")
				await step(18)
			Input.action_press(move)
			var used := false
			for i in 120:
				await step(1)
				used = used or not player.machine.is_in(&"Move")
				if i == 3:
					Input.action_release(move)
				if player.global_position.x < edge:
					break
			for a in ACTIONS:
				Input.action_release(a)
			if not in_the_air:
				assert_true(used, "%s was really used" % move)
			assert_true(player.global_position.x >= edge, "%s (jumping: %s) stops at the rocks (x %d, edge %d)" % [move, in_the_air, player.global_position.x, edge])
			await step(30)


func test_the_rockfall_is_much_taller_than_a_jump() -> void:
	await _load()
	var seal: Rockfall = level.get_node("SummitSeal")
	_stand_at("SummitPath")
	level.player.global_position.x = seal.global_position.x + 80.0 + 8.0  # right against it
	level.player.global_position.y = seal.global_position.y + 128.0
	await step(10)
	assert_true(level.player.is_on_floor(), "he stands at its foot")
	assert_true(level.player.global_position.y - seal.global_position.y > level.player.jump_height + 32.0, "too tall (%d px)" % (level.player.global_position.y - seal.global_position.y))


func test_his_line_comes_once_and_never_interrupts_a_jump() -> void:
	await _load()
	_stand_at("SummitPath")
	Input.action_press("move_left")
	for i in 160:
		if i % 40 == 0:
			Input.action_press("jump")
		elif i % 40 == 25:
			Input.action_release("jump")
		await step(1)
	Input.action_release("jump")
	assert_true(not CutsceneDirector.is_playing(tree), "not while he tries to jump over")
	await step(90)
	assert_true(CutsceneDirector.is_playing(tree), "once he stands there, he speaks")
	Input.action_release("move_left")
	var said := await _listen()
	assert_true(said.size() == StoryText.ROCKFALL_HINT.size(), "all of it (%s)" % [said])
	_stand_at("Peak")
	await step(20)
	_stand_at("SummitPath")
	Input.action_press("move_left")
	await step(120)
	assert_true(not CutsceneDirector.is_playing(tree), "only once")


func test_no_line_and_no_rock_once_the_way_is_open() -> void:
	await _load()
	Quests.give("stolen_wife")
	await step(2)
	assert_true(level.get_node_or_null("SummitSeal") == null, "gone at once")
	_stand_at("SummitPath")
	Input.action_press("move_left")
	for i in 200:
		await step(1)
		assert_true(not CutsceneDirector.is_playing(tree), "nothing to say")
		if level.player.global_position.x < -3090.0 or not failures.is_empty():
			break
	assert_true(level.player.global_position.x < -3090.0, "he walks up to the fog gate (x %d)" % level.player.global_position.x)
	await _quit_and_return()
	assert_true(level.get_node_or_null("SummitSeal") == null, "still gone after quitting: taking the quest saved")


func test_the_map_shows_the_rock_while_it_stands() -> void:
	await _load()
	var at := Vector2(-3050, -1380)  # inside the heap, above the slope
	assert_true(await _is_rock_on_the_map(at), "rock")
	Quests.give("stolen_wife")
	await step(2)
	assert_true(not await _is_rock_on_the_map(at), "then open air")


func _is_rock_on_the_map(world: Vector2) -> bool:
	var map := MapScreen.open(level)
	var pixel := Vector2i(map._to_picture(world))
	var rock := map._bake_ground().get_pixelv(pixel).is_equal_approx(MapScreen.ROCK)
	tree.paused = false
	map.free()
	await step(1)
	return rock


# ---------- Resting there ----------

func test_the_summit_shrine_wakes_you_on_the_near_side() -> void:
	GameState.shrine_id = "summit"
	await _load()
	await step(20)
	var seal: Node2D = level.get_node("SummitSeal")
	assert_true(level.player.is_on_floor() and level.player.global_position.x > seal.global_position.x + 80.0, "on the floor, below the rocks")
	for e in level.get_children():
		if e is Enemy and not e is Boss:
			assert_true(not e.can_see_player(), "%s doesn't see the shrine" % e.name)


# ---------- Corin and Elsbeth ----------

func test_corin_offers_then_reminds() -> void:
	await _load()
	var mark: Node2D = level.get_node("Corin/QuestMark")
	assert_true(mark.visible, "a ! over Corin")
	var said := await _talk("Corin")
	assert_true(said.size() == StoryText.CORIN_FIRST.size() + StoryText.QUEST_OFFER["stolen_wife"].size(), "his story, then the quest (%d lines)" % said.size())
	assert_true(not mark.visible, "the ! is gone")
	var ashes := GameState.ashes
	assert_true(await _talk("Corin") == [StoryText.CORIN_REPEAT[1]], "then a short reminder")
	assert_true(GameState.ashes == ashes and not GameState.has_flag("told_corin"), "and no pay for nothing")


func test_elsbeth_cannot_be_talked_to_before_the_giant_falls() -> void:
	await _load()
	Quests.give("stolen_wife")
	var held: Npc = level.get_node("ElsbethSummit")
	level.player.global_position = held.global_position + Vector2(20, 0)
	await step(10)
	assert_true(held.sprite.animation == &"sit" and not held.prompt.visible, "she sits, no prompt")
	Input.action_press("interact")
	await step(5)
	Input.action_release("interact")
	held.talk()
	await step(2)
	assert_true(not CutsceneDirector.is_playing(tree), "no talk")
	await _beat_the_giant()
	assert_true(held.sprite.animation == &"idle" and held.prompt.visible, "freed: she stands up and can be talked to")
	assert_true(await _talk("ElsbethSummit") == StoryText.ELSBETH_FREED.map(func(l): return l[1]), "her story")
	assert_true(await _talk("ElsbethSummit") == [StoryText.ELSBETH_REPEAT[1]], "then a short line")


func test_elsbeth_at_home_is_silent_until_she_is_there() -> void:
	await _load()
	var home: Npc = level.get_node("Elsbeth")
	level.player.global_position = home.global_position
	await step(5)
	home.talk()
	await step(2)
	assert_true(not home.visible and not CutsceneDirector.is_playing(tree), "nobody there")
	Quests.give("stolen_wife")
	await _beat_the_giant()
	await _talk("Corin")
	assert_true(home.visible and level.get_node_or_null("ElsbethSummit") == null, "told: she is home and nowhere else")
	assert_true(await _talk("Elsbeth") == [StoryText.ELSBETH_HOME[1]], "and has something to say")


func test_quitting_between_the_steps_loses_nothing() -> void:
	await _load()
	await _talk("Corin")
	await _quit_and_return()
	assert_true(Quests.state("stolen_wife") == "active", "the quest is kept")
	await _beat_the_giant()
	await _quit_and_return()
	assert_true(level.get_node_or_null("HornedGiant") == null and Quests.goal_marker("stolen_wife") == "Corin", "the giant stays beaten; Corin is next")
	assert_true(level.get_node("ElsbethSummit").can_talk(), "she still waits there, free")
	# Quit in the middle of telling him: not told, not paid.
	var ashes := GameState.ashes
	var rare := GameState.rare_shards
	level.player.global_position = level.get_node("Corin").global_position + Vector2(-30, 0)
	await step(5)
	level.get_node("Corin").talk()
	await step(60)
	assert_true(CutsceneDirector.is_playing(tree), "in the middle of it")
	await _quit_and_return()
	assert_true(not GameState.has_flag("told_corin") and GameState.ashes == ashes, "nothing happened yet")
	# Now all of it. No save of our own after it: his reward and "told" must be on disk together.
	assert_true((await _talk("Corin")).size() == StoryText.QUEST_THANKS["stolen_wife"].size(), "he thanks you")
	await _quit_and_return()
	assert_true(Quests.state("stolen_wife") == "done" and GameState.ashes == ashes + 500 and GameState.rare_shards == rare + 2, "done and paid (%d, %d)" % [GameState.ashes - ashes, GameState.rare_shards - rare])
	assert_true(await _talk("Corin") == [StoryText.CORIN_DONE[1]], "afterwards a new short line")
	assert_true(GameState.ashes == ashes + 500 and GameState.rare_shards == rare + 2, "and no second pay")


func test_a_giant_beaten_before_the_quest_still_ends_well() -> void:
	GameState.defeated_bosses.append("horned_giant")
	await _load()
	await _talk("Corin")
	assert_true(Quests.state("stolen_wife") == "done" and GameState.ashes == 500, "thanked and paid at once")
	assert_true(await _talk("Corin") == [StoryText.CORIN_DONE[1]], "never stuck")
	assert_true(GameState.ashes == 500, "paid once")
	await step(2)
	assert_true(level.get_node_or_null("SummitSeal") == null, "and the path is open")
