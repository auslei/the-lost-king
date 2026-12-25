extends TestCase
## The map screen: the branches that test_map.gd and test_epic_map.gd don't cover.

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const ARENA := "res://scenes/levels/arena.tscn"

var level: Level


func after_each() -> void:
	tree.paused = false
	TouchControls.force_touch = false
	for a in ["open_map", "map_page", "ui_cancel", "block"]:
		Input.action_release(a)
	_key(KEY_TAB, false)
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(2)


func _load(scene := CEMETERY) -> void:
	GameState.set_flag("intro_seen")
	level = load(scene).instantiate()
	tree.root.add_child(level)
	await step(3)
	level.player.hurtbox.invincible = true


func _open() -> MapScreen:
	var map := MapScreen.open(level)
	await step(2)
	return map


func _map() -> MapScreen:
	return tree.get_first_node_in_group("map_screen")


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _tap_key(code: Key) -> void:
	for down in [true, false]:
		_key(code, down)
		await step(4)


## A finger tap in the middle of a button.
func _tap(button: Button) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = tree.root.get_final_transform() * button.get_global_rect().get_center()
		e.pressed = down
		Input.parse_input_event(e)
		await step(2)


func _button(map: MapScreen, text: String) -> Button:
	for b: Button in map.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


## What the map draws at a world position: ROCK, LEDGE, LADDER or black (air).
func _drawn_at(map: MapScreen, world: Vector2) -> Color:
	return map._bake_ground().get_pixelv(Vector2i(map._to_picture(world)))


# ---------- Opening and closing ----------

func test_the_tab_key_works_on_the_log_page_too() -> void:
	await _load()
	await _tap_key(KEY_TAB)
	assert_true(_map() != null, "Tab opens the map")
	if _map() == null:
		return
	await _tap_key(KEY_Q)
	assert_true(_map().showing_log(), "Q shows the log")
	assert_true(_map().get_viewport().gui_get_focus_owner() is Button, "a quest is selected, so Godot listens for Tab")
	await _tap_key(KEY_TAB)
	assert_true(_map() == null and not tree.paused, "Tab still closes")


func test_the_game_waits_until_every_button_is_let_go() -> void:
	await _load()
	var map := await _open()
	Input.action_press("block")
	map.close()
	await step(5)
	assert_true(tree.paused and not map.visible, "hidden, but the game still waits for the held button")
	Input.action_release("block")
	await step(3)
	assert_true(not tree.paused and _map() == null, "let go: on with the game")


func test_it_may_open_only_while_you_steer_the_knight() -> void:
	await _load()
	assert_true(MapScreen.can_open(level), "walking about: yes")
	var boss: Boss = level.get_node("BellWarden")
	boss.wake()
	await step(2)
	assert_true(MapScreen.can_open(level), "in a boss fight: yes")
	level.player.machine.change_to(&"Scripted")
	assert_true(not MapScreen.can_open(level), "in a scene: no")
	level.player.machine.change_to(&"Dead")
	assert_true(not MapScreen.can_open(level), "dead: no")


func test_the_arena_has_a_map_without_a_goal() -> void:
	await _load(ARENA)
	Quests.give("where_am_i")
	await step(3)
	var map := await _open()
	assert_true(map.goal_position() == Vector2.INF and not map.goal_is_off_view(), "no goal, no arrow")
	assert_true(map.is_seen(level.player.global_position), "exploring works there too")
	map.show_log(true)
	await step(2)
	assert_true(map.showing_log(), "and so does the log")


func test_choosing_a_quest_in_the_log_moves_the_goal() -> void:
	await _load()
	GameState.set_flag("met_wanderer")
	Quests.give("beast_below")
	Quests.give("silence_the_bell")
	var map := await _open()
	var before := map.goal_position()
	map.show_log(true)
	await step(2)
	map._log.choose("beast_below")
	map.show_log(false)
	assert_true(before != Vector2.INF and map.goal_position() != before, "the ! moved")
	assert_true(map._quest_line.text.begins_with(Quests.find("beast_below").title), "the line below names it")


func test_arrows_on_the_log_page_do_not_move_the_map() -> void:
	await _load()
	var map := await _open()
	map.show_log(true)
	var before := map.view_center()
	Input.action_press("ui_right")
	await step(10)
	Input.action_release("ui_right")
	assert_true(map.view_center() == before, "the map stays where it was")


# ---------- What is drawn ----------

func test_the_ground_picture_matches_the_level() -> void:
	await _load()
	var map := await _open()
	assert_true(_drawn_at(map, Vector2(150, -20)) == Color.BLACK, "air above the ground (grass blades too)")
	assert_true(_drawn_at(map, Vector2(150, 8)) == MapScreen.ROCK, "the ground")
	assert_true(_drawn_at(map, Vector2(150, 100)) == MapScreen.ROCK, "hollow ground is rock too")
	assert_true(_drawn_at(map, Vector2(2688, 300)) == Color.BLACK, "a hall below")
	assert_true(_drawn_at(map, Vector2(1000, -110)) != Color.BLACK, "a ledge")
	var slopes := level.ground.get_used_cells_by_id(-1, Vector2i(25, 4))  # a low "\" ramp: top right is air
	var corner := Vector2(slopes[0] * 16)
	assert_true(_drawn_at(map, corner + Vector2(12, 4)) == Color.BLACK, "above a slope")
	assert_true(_drawn_at(map, corner + Vector2(4, 12)) == MapScreen.ROCK, "below a slope")


func test_secret_rooms_look_like_rock_until_opened() -> void:
	await _load()
	var map := await _open()
	for room in ["GraveAlcove", "HillCrypt", "VillageAttic"]:
		var cover: SecretCover = level.get_node("Cover" + room)
		var wall: BreakableWall = level.get_node("Wall" + room)
		var inside := cover.global_position + Vector2(24, 24)
		var in_wall := wall.global_position + Vector2(8, 8)
		assert_true(_drawn_at(map, inside) == MapScreen.ROCK, "%s is hidden" % room)
		assert_true(_drawn_at(map, in_wall) == MapScreen.ROCK, "%s: so is its wall" % room)
		cover.reveal()
		assert_true(_drawn_at(map, inside) == Color.BLACK, "%s shows once opened" % room)
		wall.free()
		assert_true(_drawn_at(map, in_wall) == Color.BLACK, "%s: the broken wall is a way through" % room)


# ---------- Exploring ----------

func test_what_counts_as_been_there() -> void:
	await _load()
	level.player.global_position = Vector2(2688, 0)
	await step(3)
	var map := await _open()
	assert_true(map.is_seen(Vector2(2850, -100)), "what the screen shows")
	assert_true(not map.is_seen(Vector2(3300, 0)), "not what is further off")
	assert_true(not map.is_seen(Vector2(2688, 300)), "not the hall under your feet")
	map.close()
	await step(3)
	level.player.global_position = Vector2(2688, 352)
	await step(3)
	map = await _open()
	assert_true(map.is_seen(Vector2(2688, 300)), "the hall, once you are in it")
	assert_true(not map.is_seen(Vector2(2688, 736)), "not the one below that")


func test_exploring_does_not_write_the_save_file() -> void:
	await _load()
	GameState.save()
	var before := FileAccess.get_file_as_string(GameState.save_path)
	level.player.global_position = Vector2(700, 0)
	await step(5)
	assert_true(GameState.explored[CEMETERY].has(Level.cell_of(Vector2(700, 0))), "marked in memory")
	assert_true(FileAccess.get_file_as_string(GameState.save_path) == before, "the file is left alone")


func test_explored_places_survive_a_save_and_damage_is_dropped() -> void:
	var cells := {Vector2i(3, -2): true, Vector2i(-40, 7): true}
	GameState.explored = {CEMETERY: cells.duplicate()}
	GameState.save()
	GameState.reset()
	assert_true(GameState.explored.is_empty(), "a new game knows nothing")
	GameState.load_game()
	assert_true(GameState.explored == {CEMETERY: cells}, "back as it was (%s)" % [GameState.explored])
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 2, "explored": {CEMETERY: "1,2 x,1 3 4,5,6 1e3,2 , -7,8"}}))
	f.close()
	GameState.load_game()
	assert_true(GameState.explored[CEMETERY] == {Vector2i(1, 2): true, Vector2i(-7, 8): true},
			"only the good cells are kept (%s)" % [GameState.explored])


# ---------- Phones ----------

func test_on_a_phone_everything_can_be_tapped_and_dragged() -> void:
	TouchControls.force_touch = true
	await _load()
	var map := await _open()
	await _tap(_button(map, "Quests"))
	assert_true(map.showing_log(), "tapping Quests shows the log")
	await _tap(_button(map, "Map"))
	assert_true(not map.showing_log(), "tapping Map goes back")
	var before := map.view_center()
	var e := InputEventScreenDrag.new()
	e.position = Vector2(200, 120)
	e.relative = Vector2(-30, 0)
	tree.root.push_input(e, true)
	assert_near(map.view_center().x, before.x + 30.0 * MapScreen.SCALE, 1.0, "the map follows the finger")
	await _tap(_button(map, "Close"))
	await step(3)
	assert_true(_map() == null and not tree.paused, "tapping Close closes it")


func test_without_a_touch_screen_there_is_no_close_button() -> void:
	await _load()
	var map := await _open()
	assert_true(_button(map, "Close") == null, "keys and pad have their own")


func test_the_touch_map_button_opens_the_map() -> void:
	TouchControls.force_touch = true
	await _load()
	var row: Array = TouchControls.BUTTONS.filter(func(b): return b[0] == "open_map")[0]
	var at: Vector2 = Vector2(tree.root.get_visible_rect().size.x + row[3].x, row[3].y)
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = at
		e.pressed = down
		tree.root.push_input(e, true)
		await step(3)
	assert_true(_map() != null and tree.paused, "tapping MAP opens it")


## The save file on disk, read back into a fresh GameState: does it know this place?
func _saved_place(at: Vector2) -> bool:
	GameState.reset()
	GameState.load_game()
	return GameState.explored.get(CEMETERY, {}).has(Level.cell_of(at))


func test_closing_the_map_saves_the_places_you_explored() -> void:
	await _load()
	var at := Vector2(2688, 352)
	level.player.global_position = at
	await step(20)
	var map := MapScreen.open(level)
	await step(2)
	map.close()
	assert_true(_saved_place(at), "the new place is in the save file")


func test_quitting_or_switching_away_saves_the_places_you_explored() -> void:
	for what in [Node.NOTIFICATION_WM_CLOSE_REQUEST, Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT]:
		GameState.delete_save()
		await _load()
		var at := Vector2(2688, 352)
		level.player.global_position = at
		await step(20)
		level.notification(what)
		assert_true(_saved_place(at), "saved on notification %d" % what)
		level.queue_free()
		await step(2)


func test_a_new_place_is_saved_within_ten_seconds_without_quitting() -> void:
	await _load()
	var at := Vector2(2688, 352)
	level.player.hurtbox.invincible = true
	level.player.global_position = at
	await step(20)
	GameState.save_path = GameState.save_path.replace(".json", "_timer.json")  # nobody else writes this one
	await step(int(Level.EXPLORE_SAVE_TIME * 60.0) + 30)
	assert_true(_saved_place(at), "saved by the timer (browsers never say they are closing)")
	DirAccess.remove_absolute(GameState.save_path)


func test_quitting_during_a_talk_keeps_the_places_but_not_the_talk() -> void:
	await _load()
	var at := level.player.global_position
	(level.get_node("Mara") as Npc).talk()
	await step(3)
	level.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_true(_saved_place(at), "the place is saved")
	assert_true(not GameState.has_flag("met_mara"), "the half-heard talk will play again")


func test_quitting_during_the_intro_saves_nothing() -> void:
	level = load(CEMETERY).instantiate()  # a new game: the intro starts
	tree.root.add_child(level)
	await step(10)
	assert_true(CutsceneDirector.is_playing(tree), "the intro is playing")
	level.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_true(not FileAccess.file_exists(GameState.save_path), "so it plays again next time")
