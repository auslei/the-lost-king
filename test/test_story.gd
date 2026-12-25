extends TestCase
## M8: story flags, dialogue box, cutscene director, intro, NPC, trigger zone.

const ARENA := "res://scenes/levels/arena.tscn"

var arena: Level


func after_each() -> void:
	for a in ["interact", "move_right"]:
		Input.action_release(a)
	if is_instance_valid(arena):
		arena.queue_free()
	await step(2)


func _load_arena(skip_intro := true) -> void:
	if skip_intro:
		GameState.set_flag("intro_seen")
	arena = load(ARENA).instantiate()
	tree.root.add_child(arena)
	await step(3)


func _playing() -> bool:
	return CutsceneDirector.is_playing(tree)


func _box() -> DialogueBox:
	var d: CutsceneDirector = tree.get_first_node_in_group("cutscene")
	return d.box() if d else null


func _tap(action := "interact") -> void:
	Input.action_press(action)
	await step(2)
	Input.action_release(action)
	await step(2)


## Press E until the scene is over (or give up after many presses).
func _finish_cutscene() -> void:
	for i in 100:
		if not _playing():
			return
		await _tap()


# ---------- Flags ----------

func test_flags_save_and_load() -> void:
	assert_true(not GameState.has_flag("met_wanderer"), "not set yet")
	GameState.set_flag("met_wanderer")
	GameState.save()
	GameState.reset()
	assert_true(not GameState.has_flag("met_wanderer"), "reset clears")
	GameState.load_game()
	assert_true(GameState.has_flag("met_wanderer"), "loaded back")


func test_bad_flags_in_save_are_ignored() -> void:
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"flags": {"a": true, "b": "yes", "c": 3}}))
	f.close()
	GameState.load_game()
	assert_true(GameState.has_flag("a") and not GameState.has_flag("b") and not GameState.has_flag("c"), "only true counts")


# ---------- Dialogue box ----------

func test_box_types_then_finishes_then_advances() -> void:
	var box := DialogueBox.new()
	tree.root.add_child(box)
	box.show_line("Knight", "A fairly long line of text to type out.")
	await step(2)
	assert_true(box.is_typing(), "still typing")
	var moved := [false]
	box.advanced.connect(func(): moved[0] = true)
	box.press()
	assert_true(not box.is_typing() and not moved[0], "first press shows the whole line")
	box.press()
	assert_true(moved[0], "second press moves on")
	box.free()


# ---------- Intro ----------

func test_intro_plays_on_a_new_game() -> void:
	await _load_arena(false)
	assert_true(_playing(), "cutscene running")
	assert_true(arena.player.machine.is_in(&"Scripted"), "player is scripted")
	assert_true(arena.player.hurtbox.invincible, "and can't be hurt")
	var shrine: Shrine = arena.get_node("Shrine")
	assert_near(arena.player.global_position.x, shrine.global_position.x, 1.0, "wakes at the shrine")
	var x := arena.player.global_position.x
	Input.action_press("move_right")
	await step(20)
	Input.action_release("move_right")
	assert_near(arena.player.global_position.x, x, 1.0, "buttons don't move the knight during the scene")
	await step(130)  # fade in + pause
	assert_true(_box() != null and _box().line_text() == StoryText.INTRO[0][1], "first line shown")
	await _finish_cutscene()
	assert_true(not _playing(), "scene over")
	assert_true(arena.player.machine.is_in(&"Move"), "control back")
	assert_true(arena.player.hurtbox.invincible, "short safety window right after the scene")
	await step(30)
	assert_true(not arena.player.hurtbox.invincible, "can be hurt again")
	assert_true(GameState.has_flag("intro_seen"), "flag set")
	assert_true(GameState.shrine_id == "arena_start", "shrine is the respawn point")
	assert_true(FileAccess.file_exists(GameState.save_path), "saved")


func test_intro_does_not_replay() -> void:
	await _load_arena(true)
	assert_true(not _playing(), "no cutscene")
	assert_true(arena.player.machine.is_in(&"Move"), "free to move")


# ---------- NPC ----------

func _talk_to_wanderer() -> void:
	var npc: Npc = arena.get_node("OldWanderer")
	arena.player.global_position = Vector2(npc.global_position.x - 16, 0)
	await step(3)
	await _tap()


func test_first_talk_then_repeat_line() -> void:
	await _load_arena()
	await _talk_to_wanderer()
	await step(20)  # the knight steps into place first
	assert_true(_playing(), "conversation started")
	assert_true(_box().line_text() == StoryText.WANDERER_FIRST[0][1], "starts with the knight's question")
	await _finish_cutscene()
	assert_true(GameState.has_flag("met_wanderer"), "met")
	await step(5)
	assert_true(not _playing(), "the E that closed the last line doesn't restart the talk")
	await _tap()
	await step(20)
	assert_true(_playing(), "talks again")
	assert_true(_box().line_text() == StoryText.WANDERER_REPEAT[1], "repeat line second time")
	await _finish_cutscene()


func test_prompt_hidden_during_conversation() -> void:
	await _load_arena()
	await _talk_to_wanderer()
	var npc: Npc = arena.get_node("OldWanderer")
	assert_true(not npc.prompt.visible, "no 'E Talk' while talking")


# ---------- Trigger zone + director ----------

func test_fog_trigger_plays_once() -> void:
	await _load_arena()
	var zone: TriggerZone = arena.get_node("FogWarning")
	arena.player.global_position = Vector2(zone.global_position.x, 0)
	await step(3)
	assert_true(_playing(), "line plays when walking in")
	await _finish_cutscene()
	assert_true(GameState.has_flag("fog_warning"), "flag set")
	arena.player.global_position = Vector2(zone.global_position.x - 100, 0)
	await step(3)
	arena.player.global_position = Vector2(zone.global_position.x, 0)
	await step(3)
	assert_true(not _playing(), "not again")


func test_only_one_cutscene_at_a_time() -> void:
	await _load_arena()
	var first := CutsceneDirector.run(arena, Cutscene.OneLine.new("Knight", "One."))
	var second := CutsceneDirector.run(arena, Cutscene.OneLine.new("Knight", "Two."))
	assert_true(first != null and second == null, "second refused while first plays")
	await _finish_cutscene()


func test_knight_steps_beside_npc_and_faces_it() -> void:
	await _load_arena()
	var npc: Npc = arena.get_node("OldWanderer")
	arena.player.global_position = Vector2(npc.global_position.x + 4, 0)  # standing almost on it
	await step(3)
	await _tap()
	await step(30)
	assert_near(arena.player.global_position.x, npc.global_position.x + 28.0, 4.0, "stepped beside it")
	assert_true(arena.player.facing() < 0.0, "faces the NPC")
	await _finish_cutscene()



# ---------- Review fixes ----------

func test_trigger_waits_until_player_is_free() -> void:
	await _load_arena()
	var zone: TriggerZone = arena.get_node("FogWarning")
	arena.player.global_position = Vector2(zone.global_position.x, 0)
	arena.player.machine.change_to(&"Hurt", {"from": Vector2(zone.global_position.x + 50, -20)})
	await step(1)
	assert_true(not _playing(), "not while hurt")
	await step(40)
	assert_true(_playing(), "plays once free again (still inside)")
	await _finish_cutscene()


func test_blocked_walk_gives_up() -> void:
	await _load_arena()
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, 100)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(-300, -50)
	arena.add_child(wall)
	arena.player.global_position = Vector2(-340, 0)
	var d := CutsceneDirector.run(arena, Cutscene.OneLine.new("Knight", "Hm."))  # stays open until E
	await step(2)
	await d.walk(arena.player, -200.0)  # the wall is in the way
	assert_true(arena.player.global_position.x < -300.0, "stopped at the wall, and the walk returned")
	await _finish_cutscene()


func test_existing_save_skips_the_intro() -> void:
	GameState.shrine_id = "arena_start"  # a save from before M8
	arena = load(ARENA).instantiate()
	tree.root.add_child(arena)
	await step(3)
	assert_true(not _playing(), "no intro for a game already under way")
	assert_true(GameState.has_flag("intro_seen"), "and it won't come later")


func test_enemies_freeze_during_a_scene() -> void:
	await _load_arena()
	var skel: Enemy = arena.get_node("Skeleton")
	CutsceneDirector.run(arena, Cutscene.OneLine.new("Knight", "Hold still."))
	await step(2)
	var x := skel.global_position.x
	await step(40)
	assert_near(skel.global_position.x, x, 0.5, "skeleton doesn't move")
	await _finish_cutscene()


func test_repeat_chat_does_not_save() -> void:
	GameState.set_flag("met_wanderer")
	await _load_arena()
	await _talk_to_wanderer()
	await step(20)
	await _finish_cutscene()
	assert_true(not FileAccess.file_exists(GameState.save_path), "nothing new to save")


func test_every_pose_in_a_scene_is_one_the_knight_has() -> void:
	var knight: Node = load("res://scenes/player/player.tscn").instantiate()
	var frames: SpriteFrames = knight.get_node("Body/Sprite").sprite_frames
	knight.free()
	var pose := RegEx.create_from_string("pose\\([^&]*&\"([a-z_]+)\"")
	for file in DirAccess.get_files_at("res://scenes/cutscenes"):
		if file.ends_with(".gd"):
			for found in pose.search_all(FileAccess.get_file_as_string("res://scenes/cutscenes/" + file)):
				assert_true(frames.has_animation(found.get_string(1)), "%s: %s" % [file, found.get_string(1)])
