extends TestCase
## On-screen touch controls for phones (scenes/ui/touch_controls.gd).
## Touches are faked with Viewport.push_input, in game-screen pixels.

const ARENA := "res://scenes/levels/arena.tscn"
const STICK_ACTIONS := ["move_left", "move_right", "move_up", "move_down", "interact"]

var controls: TouchControls
var level: Node


func after_each() -> void:
	if is_instance_valid(controls):
		controls.release_all()
		controls.queue_free()
	if is_instance_valid(level):
		level.queue_free()
	tree.paused = false
	TouchControls.force_touch = false
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_mouse(Vector2.ZERO, false)
	for a in STICK_ACTIONS + ["jump"]:
		Input.action_release(a)
	await step(1)


func _add(show := true) -> void:
	controls = TouchControls.new()
	controls.always_show = show
	tree.root.add_child(controls)
	await step(2)


func _touch(at: Vector2, pressed: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = pressed
	tree.root.push_input(e, true)


func _drag(at: Vector2, finger := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = at
	tree.root.push_input(e, true)


func _mouse(at: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	Input.parse_input_event(e)


func _pad() -> Node2D:
	return controls.get_child(0)


## Where a button's centre is on screen.
func _centre(action: String) -> Vector2:
	return controls.button_centre(action)


func test_every_button_presses_a_real_action_once() -> void:
	var seen := {}
	for b in TouchControls.BUTTONS:
		if b[0] != "attack":  # attack_light or attack_heavy, see test_phone_buttons.gd
			assert_true(InputMap.has_action(b[0]), "%s is an Input action" % b[0])
		assert_true(not seen.has(b[0]), "%s has only one button" % b[0])
		seen[b[0]] = true
	for a in ["jump", "attack", "dodge", "block", "weapon_skill", "open_map"]:
		assert_true(seen.has(a), "there is a button for %s" % a)
	for a in ["switch_weapon", "drink"]:
		assert_true(InputMap.has_action(a) and a in TouchControls.HUD_TAPS.values(), "%s is a tap on the HUD" % a)


func test_hidden_without_a_touch_screen_unless_forced() -> void:
	await _add(false)
	assert_true(not DisplayServer.is_touchscreen_available(), "tests run without a touch screen")
	assert_true(not _pad().visible, "no touch screen: hidden")
	controls.queue_free()
	await _add(true)
	assert_true(_pad().visible, "forced: shown")


func test_buttons_fit_on_screen_without_overlapping() -> void:
	await _add()
	var screen := controls._screen()
	var b := TouchControls.BUTTONS
	for i in b.size():
		var c := _centre(b[i][0])
		var r: float = b[i][1]
		assert_true(Rect2(Vector2(r, r), screen - Vector2(r, r) * 2).has_point(c), "%s is fully on screen" % b[i][0])
		for j in range(i + 1, b.size()):
			assert_true(c.distance_to(_centre(b[j][0])) >= r + b[j][1], "%s and %s don't overlap" % [b[i][0], b[j][0]])


func test_tapping_a_button_presses_its_action() -> void:
	await _add()
	_touch(_centre("jump"), true)
	await step(2)
	assert_true(Input.is_action_pressed("jump"), "touching JMP holds jump")
	_touch(_centre("jump"), false)
	await step(2)
	assert_true(not Input.is_action_pressed("jump"), "lifting the thumb lets go")


func test_joystick_walks_both_ways_and_lets_go() -> void:
	await _add()
	var start := Vector2(60, controls._screen().y - 60)
	_touch(start, true)
	_drag(start + Vector2(controls.stick_radius, 0))
	await step(2)
	assert_near(Input.get_action_strength("move_right"), 1.0, 0.01, "full push right = full speed")
	assert_true(not Input.is_action_pressed("move_left"), "not left at the same time")
	_drag(start - Vector2(controls.stick_radius * 0.45, 0))
	await step(2)
	assert_true(Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"), "push left walks left")
	assert_true(Input.get_action_strength("move_left") < 1.0, "a half push walks slower")
	_drag(start + Vector2(controls.stick_radius * 0.1, 0))
	await step(2)
	assert_true(not Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"), "inside the dead zone: standing")
	_touch(start, false)
	await step(2)
	assert_true(controls.stick() == Vector2.ZERO, "lifting the thumb centres the stick")


func test_pushing_up_interacts_and_down_presses_down() -> void:
	await _add()
	var start := Vector2(60, controls._screen().y - 60)
	_touch(start, true)
	_drag(start + Vector2(0, -controls.stick_radius))
	await step(2)
	assert_true(Input.is_action_pressed("interact") and Input.is_action_pressed("move_up"), "up = interact (like the Up arrow)")
	_drag(start + Vector2(0, controls.stick_radius))
	await step(2)
	assert_true(not Input.is_action_pressed("interact"), "letting go of up stops interact")
	assert_true(Input.is_action_pressed("move_down"), "down = move_down")
	_touch(start, false)
	await step(2)
	for a in STICK_ACTIONS:
		assert_true(not Input.is_action_pressed(a), "%s released when the thumb lifts" % a)


func test_touches_on_the_right_side_do_not_steer() -> void:
	await _add()
	var at := Vector2(controls._screen().x * 0.6, 40)  # right side, on no button
	_touch(at, true)
	_drag(at + Vector2(controls.stick_radius, 0))
	await step(2)
	assert_true(not Input.is_action_pressed("move_right"), "right side is not the joystick")
	_touch(at, false)


func test_joystick_never_releases_a_held_key() -> void:
	await _add()
	Input.action_press("move_right")  # e.g. a keyboard on a tablet
	var start := Vector2(60, controls._screen().y - 60)
	_touch(start, true)
	_touch(start, false)
	await step(2)
	assert_true(Input.is_action_pressed("move_right"), "the key is still held")


func test_pausing_hides_the_controls_and_lets_go() -> void:
	await _add()
	var start := Vector2(60, controls._screen().y - 60)
	_touch(start, true)
	_drag(start + Vector2(controls.stick_radius, 0))
	await step(2)
	assert_true(Input.is_action_pressed("move_right"), "walking")
	tree.paused = true  # a menu opened
	await step(2)
	assert_true(not _pad().visible, "hidden behind the menu")
	assert_true(not Input.is_action_pressed("move_right"), "nothing stays held")
	tree.paused = false
	await step(2)
	assert_true(_pad().visible, "back after the menu")


func test_upright_phone_shows_turn_sideways_notice() -> void:
	var old_size := tree.root.content_scale_size
	var old_aspect := tree.root.content_scale_aspect
	await _add()
	assert_true(not controls._notice.visible, "sideways: no notice")
	tree.root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	tree.root.content_scale_size = Vector2i(270, 480)  # a tall screen
	await step(2)
	var upright := controls._notice.visible and not _pad().visible
	var waited := tree.paused
	tree.root.content_scale_size = old_size
	tree.root.content_scale_aspect = old_aspect
	await step(2)
	assert_true(upright, "upright: notice shown, controls hidden")
	assert_true(waited, "upright: the game waits (paused)")
	assert_true(not tree.paused, "turned back: the game runs again")
	assert_true(not controls._notice.visible and _pad().visible, "turned back: controls return")


func test_upright_does_not_unpause_a_menu() -> void:
	var old_size := tree.root.content_scale_size
	var old_aspect := tree.root.content_scale_aspect
	await _add()
	tree.paused = true  # a menu is open
	tree.root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	tree.root.content_scale_size = Vector2i(270, 480)
	await step(2)
	tree.root.content_scale_size = old_size
	tree.root.content_scale_aspect = old_aspect
	await step(2)
	assert_true(tree.paused, "the menu's pause is left alone")


func test_leaving_the_level_lets_go_of_the_stick() -> void:
	await _add()
	var start := Vector2(60, controls._screen().y - 60)
	_touch(start, true)
	_drag(start + Vector2(0, -controls.stick_radius))  # up at a shrine: rest = level reload
	await step(2)
	assert_true(Input.is_action_pressed("interact"), "holding up")
	controls.free()
	assert_true(not Input.is_action_pressed("interact") and not Input.is_action_pressed("move_up"), "nothing stuck after the reload")


func test_walking_with_a_raised_thumb_does_not_interact() -> void:
	await _add()
	var start := Vector2(60, controls._screen().y - 60)
	_touch(start, true)
	_drag(start + Vector2(0.76, -0.65) * controls.stick_radius)
	await step(2)
	assert_true(Input.is_action_pressed("move_right"), "walking right")
	assert_true(not Input.is_action_pressed("interact"), "mostly sideways: no interact")
	_touch(start, false)


func _menu_button() -> Array:
	var b := Button.new()
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.position = Vector2(180, 130)
	b.size = Vector2(60, 30)
	var hits := [0]
	b.pressed.connect(func(): hits[0] += 1)
	controls.add_child(b)
	return [b, hits]


func test_second_finger_taps_reach_menu_buttons() -> void:
	await _add()
	var made := _menu_button()
	tree.paused = true  # shrine menu open
	await step(2)
	_mouse(Vector2.ZERO, true)  # the left thumb still rests on the screen (Godot's mouse finger)
	# Godot's Buttons take touches from any finger themselves; nothing to forward.
	_touch(Vector2(210, 145), true, 1)
	_touch(Vector2(210, 145), false, 1)
	await step(1)
	assert_true(made[1][0] == 1, "right-thumb tap pressed the button exactly once (got %d)" % made[1][0])


func test_title_screen_shows_touch_hint_on_phones() -> void:
	for touch in [false, true]:
		TouchControls.force_touch = touch
		var title: Node = load("res://scenes/ui/title_screen.tscn").instantiate()
		tree.root.add_child(title)
		await step(1)
		assert_true(title.get_node("Controls/List").visible != touch, "keyboard list only without touch (touch=%s)" % touch)
		assert_true(title.has_node("Controls/TouchHint") == touch, "touch hint only with touch (touch=%s)" % touch)
		title.free()


func test_every_level_gets_touch_controls() -> void:
	GameState.set_flag("intro_seen")
	level = load(ARENA).instantiate()
	tree.root.add_child(level)
	await step(2)
	var found := level.get_children().filter(func(c): return c is TouchControls)
	assert_true(found.size() == 1, "the level added one TouchControls")


func test_tapping_advances_dialogue() -> void:
	var box := DialogueBox.new()
	tree.root.add_child(box)
	box.show_line(StoryText.KNIGHT, "A long line that is still typing itself out.")
	await step(2)
	assert_true(box.is_typing(), "typing")
	_touch(Vector2(200, 100), true)
	assert_true(not box.is_typing(), "first tap finishes the line")
	var advanced := [false]
	box.advanced.connect(func(): advanced[0] = true)
	_touch(Vector2(200, 100), true)
	assert_true(not advanced[0], "a second finger in the same frame doesn't skip the line")
	await step(1)
	_touch(Vector2(200, 100), true)
	assert_true(advanced[0], "the next tap moves on")
	box.queue_free()


func test_prompts_are_one_word_on_phones() -> void:
	assert_true(TouchControls.prompt("Up/Y  Rest") == "Up/Y  Rest", "PC: keyboard words")
	TouchControls.force_touch = true
	assert_true(TouchControls.prompt("Up/Y  Rest") == "Rest", "phone: just what a tap does")
	var shrine: Node = load("res://scenes/world/shrine.tscn").instantiate()
	tree.root.add_child(shrine)
	assert_true(shrine.prompt.text == "Rest", "the shrine uses it")
	shrine.free()
