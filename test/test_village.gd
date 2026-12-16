extends TestCase
## Hollowmere: villagers' talks, the hidden door, and the "To be continued" end screen.

const ARENA := "res://scenes/levels/arena.tscn"

var arena: Level


func after_each() -> void:
	for a in ["interact", "move_right"]:
		Input.action_release(a)
	tree.paused = false
	for n in tree.root.get_children():
		if n is EndScreen or n.scene_file_path == EndScreen.TITLE:
			n.queue_free()
	if tree.current_scene and tree.current_scene.scene_file_path == EndScreen.TITLE:
		tree.current_scene = null
	if is_instance_valid(arena):
		arena.queue_free()
	await step(2)


func _load_arena() -> void:
	GameState.set_flag("intro_seen")
	arena = load(ARENA).instantiate()
	tree.root.add_child(arena)
	await step(3)


func _playing() -> bool:
	return CutsceneDirector.is_playing(tree)


func _box() -> DialogueBox:
	var d: CutsceneDirector = tree.get_first_node_in_group("cutscene")
	return d.box() if d else null


func _tap() -> void:
	Input.action_press("interact")
	await step(2)
	Input.action_release("interact")
	await step(2)


func _finish_cutscene() -> void:
	for i in 100:
		if not _playing():
			return
		await _tap()


## Puts `scene` in the arena just in front of the knight.
func _place(path: String) -> Node2D:
	var node: Node2D = load(path).instantiate()
	arena.add_child(node)
	node.global_position = arena.player.global_position + Vector2(20, 0)
	await step(3)
	return node


func test_each_villager_talks_then_repeats() -> void:
	await _load_arena()
	for v in [["elder", StoryText.ELDER_FIRST, StoryText.ELDER_REPEAT],
			["mara", StoryText.MARA_FIRST, StoryText.MARA_REPEAT],
			["bram", StoryText.BRAM_FIRST, StoryText.BRAM_REPEAT]]:
		var npc: Npc = await _place("res://scenes/npcs/villager_%s.tscn" % v[0])
		npc.talk()
		await step(30)  # the knight steps beside them first
		assert_true(_playing() and _box().line_text() == v[1][0][1], "%s: first talk starts" % v[0])
		await _finish_cutscene()
		assert_true(GameState.has_flag("met_" + v[0]), "%s: remembered" % v[0])
		await step(5)
		npc.talk()
		await step(30)
		assert_true(_playing() and _box().line_text() == v[2][1], "%s: repeat line after" % v[0])
		await _finish_cutscene()
		npc.queue_free()
		await step(2)


func test_villagers_have_animated_sprites() -> void:
	for v in ["elder", "mara", "bram"]:
		var npc: Npc = load("res://scenes/npcs/villager_%s.tscn" % v).instantiate()
		var sprite := npc.get_node("Sprite") as AnimatedSprite2D
		assert_true(sprite != null and sprite.sprite_frames.get_frame_count(&"idle") > 1, "%s idles" % v)
		npc.free()


func test_hidden_door_prompt_only_when_free_on_the_floor() -> void:
	await _load_arena()
	var door: HiddenDoor = await _place("res://scenes/world/hidden_door.tscn")
	arena.player.global_position = door.global_position
	await step(3)
	assert_true(door.prompt.visible, "standing at it: prompt shows")
	arena.player.global_position = door.global_position + Vector2(200, 0)
	await step(3)
	assert_true(not door.prompt.visible, "away from it: no prompt")


func test_hidden_door_leads_to_the_end_screen() -> void:
	await _load_arena()
	var door: HiddenDoor = await _place("res://scenes/world/hidden_door.tscn")
	door.enter()
	await step(5)
	assert_true(_playing() and _box().line_text() == StoryText.HIDDEN_DOOR[0][1], "the knight speaks first")
	assert_true(arena.get_children().filter(func(c): return c is EndScreen).is_empty(), "no end screen yet")
	await _finish_cutscene()
	await step(2)
	var screens := arena.get_children().filter(func(c): return c is EndScreen)
	assert_true(screens.size() == 1, "end screen after the lines")
	assert_true(tree.paused, "the game stops behind it")
	assert_true(GameState.has_flag("game_finished"), "finishing is saved")


func test_end_screen_waits_then_goes_back_to_title() -> void:
	await _load_arena()
	var screen := EndScreen.open(arena)
	screen.wait_before_input = 0.5
	await step(2)
	var key := InputEventKey.new()
	key.keycode = KEY_Z
	key.pressed = true
	screen._input(key)
	await step(2)
	assert_true(tree.current_scene == null or tree.current_scene.scene_file_path != EndScreen.TITLE, "an early press is ignored")
	for i in 120:
		if screen.ready_for_input():
			break
		await step(1)
	assert_true(screen.ready_for_input(), "takes input after the wait")
	screen._input(key)
	await step(3)
	assert_true(tree.current_scene != null and tree.current_scene.scene_file_path == EndScreen.TITLE, "back at the title")
	assert_true(not tree.paused, "unpaused")
