extends TestCase
## Title screen: the right buttons with and without a save, New Game asks before
## wiping, Continue keeps your progress, Z presses the selected button.

const TITLE := "res://scenes/ui/title_screen.tscn"

var title: TitleScreen


func after_each() -> void:
	if is_instance_valid(title):
		title.queue_free()
	var music := Music.current(tree.root)
	if music:
		music.queue_free()
	await step(1)


func _open(with_save: bool) -> void:
	if with_save:
		GameState.ashes = 120
		GameState.save()
	elif FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(GameState.save_path)
	title = load(TITLE).instantiate()
	tree.root.add_child(title)
	await step(2)


func _focused() -> Control:
	return title.get_viewport().gui_get_focus_owner()


func test_the_game_starts_on_the_title_screen() -> void:
	assert_true(ProjectSettings.get_setting("application/run/main_scene") == TITLE, "main scene is the title")
	await _open(false)
	assert_true(title.first_level == "res://scenes/levels/cemetery.tscn", "it leads to the Cemetery")


func test_no_save_shows_start_and_quit() -> void:
	await _open(false)
	assert_true(not title.continue_button.visible, "no Continue without a save")
	assert_true(title.new_game_button.text == "Start", "the button says Start")
	assert_true(_focused() == title.new_game_button, "Start is selected")


func test_save_shows_continue_selected() -> void:
	await _open(true)
	assert_true(title.continue_button.visible, "Continue shown")
	assert_true(title.new_game_button.text == "New Game", "New Game shown")
	assert_true(_focused() == title.continue_button, "Continue is selected")


func test_continue_keeps_your_progress() -> void:
	await _open(true)
	title.continue_button.pressed.emit()
	assert_true(title.started, "into the game")
	assert_true(GameState.ashes == 120, "Ashes kept")


func test_start_without_a_save_goes_straight_in() -> void:
	await _open(false)
	title.new_game_button.pressed.emit()
	assert_true(not title.confirm.visible, "nothing to lose: no question")
	assert_true(title.started, "into the game")


func test_new_game_asks_first_and_no_keeps_the_save() -> void:
	await _open(true)
	title.new_game_button.pressed.emit()
	assert_true(title.confirm.visible and not title.menu.visible, "asks before wiping")
	assert_true(_focused() == title.no_button, "No is selected (the safe choice)")
	assert_true(not title.started, "not started yet")
	title.no_button.pressed.emit()
	assert_true(title.menu.visible and not title.confirm.visible, "back to the menu")
	assert_true(GameState.ashes == 120, "nothing wiped")


func test_new_game_yes_wipes_the_save() -> void:
	await _open(true)
	title.new_game_button.pressed.emit()
	title.yes_button.pressed.emit()
	assert_true(title.started, "into the game")
	assert_true(GameState.ashes == 0, "fresh progress")
	GameState.ashes = 999
	GameState.load_game()
	assert_true(GameState.ashes == 0, "the save file was overwritten too")


func test_z_presses_the_selected_button() -> void:
	await _open(true)
	var press := InputEventAction.new()
	press.action = "jump"
	press.pressed = true
	Input.parse_input_event(press)
	await step(2)
	assert_true(title.started, "Z / pad A pressed Continue")
	var release := InputEventAction.new()
	release.action = "jump"
	Input.parse_input_event(release)


func test_title_starts_the_level_music() -> void:
	await _open(false)
	var music := Music.current(tree.root)
	assert_true(music != null and music.stream == title.music, "Cemetery track playing on the title")


## The crash the Human hit: starting the game takes the title out of the tree
## while it is still handling the press.
func test_pressing_that_leaves_the_screen_does_not_crash() -> void:
	await _open(true)
	title.continue_button.pressed.connect(func(): tree.root.remove_child(title))
	var press := InputEventAction.new()
	press.action = "jump"
	press.pressed = true
	Input.parse_input_event(press)
	await step(2)
	assert_true(title.started, "Continue pressed")
	var release := InputEventAction.new()
	release.action = "jump"
	Input.parse_input_event(release)
	title.free()


func test_controller_a_presses_the_button_once() -> void:
	await _open(true)
	var presses := [0]
	title.continue_button.pressed.connect(func(): presses[0] += 1)
	for down in [true, false]:
		var a := InputEventJoypadButton.new()
		a.button_index = JOY_BUTTON_A
		a.pressed = down
		Input.parse_input_event(a)
		await step(2)
	assert_true(title.started, "pad A started the game")
	assert_true(presses[0] == 1, "counted once (%d)" % presses[0])


func test_controller_b_closes_the_start_over_question() -> void:
	await _open(true)
	title.new_game_button.pressed.emit()
	for down in [true, false]:
		var b := InputEventJoypadButton.new()
		b.button_index = JOY_BUTTON_B
		b.pressed = down
		Input.parse_input_event(b)
		await step(2)
	assert_true(title.menu.visible and not title.confirm.visible, "B: back to the menu")
	assert_true(not title.started and GameState.ashes == 120, "nothing wiped")
