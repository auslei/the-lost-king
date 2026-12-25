extends TestCase
## The edge cases of the phone controls (scenes/ui/touch_controls.gd and the HUD's tap areas).
## The main behaviour is in test_phone_buttons.gd.

const ARENA := "res://scenes/levels/arena.tscn"
const ACTIONS := ["attack_light", "attack_heavy", "jump", "dodge", "block", "weapon_skill", "open_map", "drink",
		"switch_weapon", "interact", "move_up", "move_down", "move_left", "move_right"]

var level: Level
var controls: TouchControls
var counts := {}  # how often each action was pressed while _run was counting


func before_each() -> void:
	GameState.set_flag("intro_seen")
	TouchControls.force_touch = true
	await _load()


func _load() -> void:
	level = load(ARENA).instantiate()
	tree.root.add_child(level)
	await step(3)
	for e in level.get_children():
		if e is Enemy:
			e.queue_free()
	controls = level.get_children().filter(func(c): return c is TouchControls)[0]
	await step(20)


func after_each() -> void:
	if is_instance_valid(controls):
		controls.release_all()
	tree.paused = false
	Engine.time_scale = 1.0
	TouchControls.force_touch = false
	if is_instance_valid(level):
		level.queue_free()
	for a in ACTIONS:
		Input.action_release(a)
	clear_audio()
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


## Waits, counting fresh presses of every action into `counts`.
func _run(frames: int) -> void:
	for i in frames:
		for a in ACTIONS:
			if Input.is_action_just_pressed(a):
				counts[a] = counts.get(a, 0) + 1
		await step(1)


func _count(action: String) -> int:
	return counts.get(action, 0)


func _nothing_held(when: String) -> void:
	for a in ACTIONS:
		assert_true(not Input.is_action_pressed(a), "%s: %s is not held" % [when, a])


func _at(button: String) -> Vector2:
	return controls.button_centre(button)


## A spot on the right side with no button, prompt or HUD on it.
func _empty_spot() -> Vector2:
	return Vector2(tree.root.get_visible_rect().size.x * 0.6, 60)


# ---------- The attack button ----------

func test_sliding_onto_attack_presses_it_and_sliding_off_lets_go() -> void:
	_touch(_empty_spot(), true, 1)
	await _run(3)
	_drag(_at("attack"), 1)
	await _run(4)
	assert_true(counts.is_empty(), "not decided yet (%s)" % counts)
	_drag(_empty_spot(), 1)
	await _run(20)
	_touch(_empty_spot(), false, 1)
	await _run(20)
	assert_true(counts == {"attack_light": 1}, "one light attack (%s)" % counts)
	_nothing_held("after sliding off")


func test_sliding_from_jump_onto_attack_and_holding_is_heavy() -> void:
	_touch(_at("jump"), true, 1)
	await _run(3)
	assert_true(Input.is_action_pressed("jump"), "jumping")
	_drag(_at("attack"), 1)
	await _run(20)
	assert_true(not Input.is_action_pressed("jump"), "slid off jump")
	_touch(_at("attack"), false, 1)
	await _run(20)
	assert_true(_count("attack_heavy") == 1 and _count("attack_light") == 0, "one heavy attack (%s)" % counts)


func test_sliding_from_attack_onto_block_attacks_once_and_blocks() -> void:
	_touch(_at("attack"), true)
	await _run(3)
	_drag(_at("block"))
	await _run(20)
	assert_true(Input.is_action_pressed("block"), "blocking")
	assert_true(_count("attack_light") == 1 and _count("attack_heavy") == 0, "one light attack (%s)" % counts)
	_touch(_at("block"), false)
	await _run(3)
	_nothing_held("after lifting")


func test_a_thumb_trembling_on_the_edge_attacks_once() -> void:
	var edge := Vector2(-controls.button_radius("attack") * TouchControls.REACH, 0)
	_touch(_at("attack") + edge * 0.98, true)
	for i in 5:
		_drag(_at("attack") + edge + Vector2(-2, 0))
		await _run(1)
		_drag(_at("attack") + edge * 0.98)
		await _run(1)
	await _run(10)
	for i in 5:  # and after the heavy attack too
		_drag(_at("attack") + edge + Vector2(-2, 0))
		await _run(5)
		_drag(_at("attack") + edge * 0.98)
		await _run(5)
	_touch(_at("attack"), false)
	await _run(20)
	assert_true(counts == {"attack_heavy": 1}, "one heavy attack in all (%s)" % counts)


func test_a_pause_during_a_hold_forgets_the_attack() -> void:
	_touch(_at("attack"), true)
	await _run(3)
	tree.paused = true
	await _run(20)
	_nothing_held("paused")
	tree.paused = false
	await _run(3)
	_drag(_at("attack") + Vector2(3, 0))  # the thumb never left the button
	await _run(20)
	_touch(_at("attack"), false)
	await _run(20)
	assert_true(counts.is_empty(), "no attack at all (%s)" % counts)
	_touch(_at("attack"), true)
	await _run(3)
	_touch(_at("attack"), false)
	await _run(10)
	assert_true(counts == {"attack_light": 1}, "a new tap works (%s)" % counts)


func test_lifting_during_a_pause_makes_no_attack() -> void:
	_touch(_at("attack"), true)
	await _run(3)
	tree.paused = true
	await _run(3)
	_touch(_at("attack"), false)
	await _run(3)
	tree.paused = false
	await _run(20)
	assert_true(counts.is_empty(), "no attack (%s)" % counts)


func test_a_cutscene_during_a_hold_forgets_the_attack_and_hides_the_buttons() -> void:
	_touch(_at("attack"), true)
	await _run(3)
	var d := CutsceneDirector.run(level, Cutscene.OneLine.new(StoryText.KNIGHT, "Hm."))
	await _run(20)
	assert_true(not controls.is_button_shown("attack"), "hidden while people talk")
	_touch(_at("attack"), false)
	await _run(3)
	# The tap that closes the last line is on the attack button: it must not attack.
	_touch(_at("attack"), true)
	await _run(4)
	_touch(_at("attack"), false)
	await _run(20)
	assert_true(not is_instance_valid(d), "the talk is over")
	assert_true(controls.is_button_shown("attack"), "the buttons are back")
	assert_true(counts.is_empty(), "nobody attacked (%s)" % counts)


func test_two_fingers_on_attack_make_one_attack() -> void:
	_touch(_at("attack"), true, 0)
	await _run(2)
	_touch(_at("attack") + Vector2(5, 0), true, 1)
	await _run(2)
	_touch(_at("attack"), false, 0)
	await _run(3)
	_drag(_at("attack") + Vector2(6, 0), 1)  # still resting there
	await _run(20)
	_touch(_at("attack"), false, 1)
	await _run(20)
	assert_true(counts == {"attack_light": 1}, "one (%s)" % counts)


func test_two_thumbs_steer_and_attack_at_once() -> void:
	var start := Vector2(60, tree.root.get_visible_rect().size.y - 60)
	_touch(start, true, 0)
	_drag(start + Vector2(controls.stick_radius, 0), 0)
	_touch(_at("attack"), true, 1)
	await _run(3)
	_touch(_at("attack"), false, 1)
	await _run(5)
	assert_true(_count("attack_light") == 1, "attacks")
	assert_true(Input.is_action_pressed("move_right"), "and still walks")
	_touch(start, false, 0)
	await _run(3)
	_nothing_held("both up")


func test_leaving_the_level_during_a_hold_or_a_tap_holds_nothing() -> void:
	_touch(_at("attack"), true)
	await _run(2)
	_touch(level.hud.tap_area("weapon").get_center(), true, 1)
	assert_true(Input.is_action_pressed("switch_weapon"), "just tapped")
	level.free()
	_nothing_held("level gone")
	_touch(Vector2.ZERO, false)
	_touch(Vector2.ZERO, false, 1)
	await _run(20)
	assert_true(_count("attack_light") + _count("attack_heavy") == 0, "no attack (%s)" % counts)


func test_a_thumb_already_down_when_the_level_loads_does_not_attack() -> void:
	_drag(_at("attack"))  # its press was never seen
	await _run(20)
	assert_true(counts.is_empty(), "nothing (%s)" % counts)


# ---------- The skill button and the map ----------

func test_a_hold_counts_through_the_freeze_of_a_landed_hit() -> void:
	_touch(_at("attack"), true)
	await _run(3)
	Engine.time_scale = 0.0  # what HitStop does for a moment
	await _run(8)
	Engine.time_scale = 1.0
	_touch(_at("attack"), false)
	await _run(10)
	assert_true(_count("attack_heavy") == 1 and _count("attack_light") == 0, "held long enough: heavy (%s)" % counts)


func test_a_touch_the_phone_cancels_makes_no_attack() -> void:
	_touch(_at("attack"), true)
	await _run(3)
	var e := InputEventScreenTouch.new()
	e.position = _at("attack")
	e.canceled = true
	tree.root.push_input(e, true)
	await _run(20)
	assert_true(_count("attack_light") == 0 and _count("attack_heavy") == 0, "no attack (%s)" % counts)
	_nothing_held("after a cancel")
	_touch(_at("attack"), true)
	await _run(3)
	_touch(_at("attack"), false)
	await _run(5)
	assert_true(_count("attack_light") == 1, "the next tap works")


func test_a_prompt_can_be_tapped_while_the_stick_is_pushed_up() -> void:
	var shrine := await _stand_at_the_shrine()
	var at := _middle(shrine.prompt)
	shrine.set_physics_process(false)  # we only count presses; it must not open its menu
	_touch(Vector2(60, 210), true)
	_drag(Vector2(60, 180))
	await _run(5)
	assert_true(_count("interact") == 1, "pushing up is one press")
	_touch(at, true, 1)
	await _run(5)
	_touch(at, false, 1)
	assert_true(_count("interact") == 2, "the tap is a fresh one (%d)" % _count("interact"))
	assert_true(Input.is_action_pressed("interact") and Input.is_action_pressed("move_up"), "the stick still holds its own")
	_touch(Vector2(60, 180), false)
	await _run(2)
	_nothing_held("stick let go")


func test_the_stick_goes_on_after_a_scene_if_the_thumb_stayed_down() -> void:
	for lifts in [false, true]:
		_touch(Vector2(60, 210), true)
		_drag(Vector2(90, 210))
		await step(2)
		assert_true(Input.is_action_pressed("move_right"), "walking")
		var scene := Node.new()
		scene.add_to_group("cutscene")
		tree.root.add_child(scene)
		await step(3)
		_nothing_held("during the scene")
		if lifts:
			_touch(Vector2(90, 210), false)
		scene.free()
		await step(3)
		_nothing_held("after it, until the thumb moves")  # it may have moved unseen, on the map for one
		_drag(Vector2(89, 210))
		await step(2)
		assert_true(Input.is_action_pressed("move_right") != lifts, "then he walks on, if the thumb never left (lifted: %s)" % lifts)
		if not lifts:
			_touch(Vector2(90, 210), false)
			await step(2)
		_nothing_held("in the end")


func test_a_thumb_that_moved_on_the_map_does_not_walk_the_old_way() -> void:
	_touch(Vector2(60, 210), true, 1)
	_drag(Vector2(90, 210), 1)
	await step(2)
	MapScreen.open(level)
	await step(3)
	var map: MapScreen = tree.root.find_children("*", "MapScreen", true, false)[0]
	_drag(Vector2(60, 210), 1)  # back to the middle; the map takes this one
	await step(2)
	map.close()
	await step(10)
	assert_true(not tree.paused, "the map is closed")
	_nothing_held("after the map")
	_drag(Vector2(30, 210), 1)
	await step(2)
	assert_true(Input.is_action_pressed("move_left"), "and the stick works on")
	_touch(Vector2(30, 210), false, 1)


func test_a_stick_still_pushed_up_after_a_talk_does_not_start_it_again() -> void:
	_touch(Vector2(60, 210), true)
	_drag(Vector2(60, 180))
	await step(2)
	var scene := Node.new()
	scene.add_to_group("cutscene")
	tree.root.add_child(scene)
	await step(3)
	scene.free()
	counts.clear()
	await _run(10)
	_drag(Vector2(61, 180))
	await _run(5)
	assert_true(_count("interact") == 0, "no new talk while he just keeps pushing up")
	_drag(Vector2(60, 210))
	await _run(2)
	_drag(Vector2(60, 180))
	await _run(3)
	assert_true(_count("interact") == 1, "a new push up works again")
	_touch(Vector2(60, 180), false)


func test_the_skill_button_needs_exactly_the_cost() -> void:
	var p := level.player
	p.focus.current = p.weapon().skill_focus_cost - 1.0
	await step(3)
	assert_true(not controls.is_button_shown("weapon_skill"), "one short: hidden")
	_touch(_at("weapon_skill"), true, 1)
	await _run(3)
	_touch(_at("weapon_skill"), false, 1)
	assert_true(_count("weapon_skill") == 0, "and its place does nothing")
	p.focus.current = p.weapon().skill_focus_cost
	await step(3)
	assert_true(controls.is_button_shown("weapon_skill"), "just enough: shown")


func test_losing_the_skill_button_while_it_is_pressed_lets_go() -> void:
	var p := level.player
	p.focus.current = p.focus.max_focus
	await step(3)
	_touch(_at("weapon_skill"), true, 1)
	await _run(2)
	p.focus.current = 0.0
	await _run(3)
	assert_true(not controls.is_button_shown("weapon_skill"), "gone")
	_nothing_held("button gone")
	p.focus.current = p.focus.max_focus
	await _run(30)
	_touch(_at("weapon_skill"), false, 1)
	await _run(3)
	assert_true(_count("weapon_skill") == 1, "pressed once (%s)" % counts)


func test_sliding_does_not_press_the_skill_or_the_map() -> void:
	level.player.focus.current = level.player.focus.max_focus
	await step(3)
	_touch(_empty_spot(), true, 1)
	for b in ["weapon_skill", "open_map"]:
		_drag(_at(b), 1)
		await _run(3)
	_touch(_empty_spot(), false, 1)
	assert_true(counts.is_empty(), "only a real tap does (%s)" % counts)


func test_a_sliding_thumb_is_never_on_two_buttons() -> void:
	var b := TouchControls.BUTTONS
	for i in b.size():
		for j in range(i + 1, b.size()):
			var reach: float = b[i][1] * controls._reach(b[i][0]) + b[j][1] * controls._reach(b[j][0])
			if "attack" in [b[i][0], b[j][0]]:
				reach += TouchControls.ATTACK_SLACK
			assert_true(_at(b[i][0]).distance_to(_at(b[j][0])) > reach, "%s and %s feel apart" % [b[i][0], b[j][0]])


func test_the_buttons_are_clear_of_the_boss_bar() -> void:
	level.hud.boss_box.show()
	await step(2)
	var bar := level.hud.boss_bar.get_global_rect().merge(level.hud.boss_name.get_global_rect()).grow(2)
	for b in TouchControls.BUTTONS:
		var r := Vector2(b[1], b[1])
		assert_true(not Rect2(_at(b[0]) - r, r * 2).intersects(bar), "%s is clear of it" % b[0])


# ---------- Tapping the HUD ----------

func test_each_potion_works_and_marks_itself() -> void:
	var p := level.player
	p.health.current = 30.0
	p.focus.current = 0.0
	for kind in ["mana", "health"]:
		var at := level.hud.tap_area(kind).get_center()
		_touch(at, true, 1)
		await _run(3)
		_touch(at, false, 1)
		assert_true(GameState.selected_potion == kind and level.hud.potion_icons[kind].selected, "%s is picked" % kind)
		await _run(60)
	assert_true(_count("drink") == 2, "one press each (%s)" % counts)
	assert_true(p.health.current > 30.0 and p.focus.current > 0.0, "health and Focus went up")
	_nothing_held("after drinking")


func test_a_refused_potion_flashes_and_is_kept() -> void:
	var refused := [0]
	level.player.potion_refused.connect(func(): refused[0] += 1)
	var had: int = GameState.potions["health"]
	_touch(level.hud.tap_area("health").get_center(), true)  # health is full
	await _run(4)
	assert_true(refused[0] == 1, "refused once")
	assert_true(level.hud.potion_icons["health"].modulate.r > 1.0, "its flask flashes")
	assert_true(GameState.potions["health"] == had, "and nothing is drunk")


func test_a_tap_on_the_hud_glows_briefly_and_does_not_steer() -> void:
	for what in ["weapon", "health", "mana"]:
		var at := level.hud.tap_area(what).get_center()
		var before := level.hud.get_child_count()
		_touch(at, true)
		assert_true(level.hud.get_child_count() == before + 1, "%s glows" % what)
		_drag(at + Vector2(controls.stick_radius, 0))
		await _run(3)
		assert_true(controls.stick() == Vector2.ZERO and not Input.is_action_pressed("move_right"), "%s: no steering" % what)
		_touch(at, false)
		await _run(30)
		assert_true(level.hud.get_child_count() == before, "%s: the glow is gone" % what)


func test_the_hud_and_prompts_ignore_taps_behind_a_menu() -> void:
	tree.paused = true
	await step(3)
	_touch(level.hud.tap_area("mana").get_center(), true)
	await _run(3)
	assert_true(counts.is_empty() and GameState.selected_potion == "health", "nothing happens (%s)" % counts)


# ---------- Prompts ----------

func _stand_at_the_shrine() -> Shrine:
	var shrine: Shrine = level.get_children().filter(func(c): return c is Shrine)[0]
	level.player.global_position = shrine.global_position
	await step(15)
	return shrine


func _middle(label: Label) -> Vector2:
	return label.get_global_transform_with_canvas() * (label.size / 2.0)


func test_a_hidden_prompt_cannot_be_tapped() -> void:
	var shrine := await _stand_at_the_shrine()
	var at := _middle(shrine.prompt)
	shrine.set_physics_process(false)
	shrine.prompt.visible = false
	_touch(at, true, 1)
	await _run(3)
	assert_true(_count("interact") == 0, "hidden: nothing")
	_touch(at, false, 1)
	shrine.prompt.visible = true
	_touch(at, true, 1)
	await _run(3)
	assert_true(_count("interact") == 1, "shown: once (%s)" % counts)


func test_a_tap_on_a_prompt_does_not_steer_but_beside_it_does() -> void:
	var shrine := await _stand_at_the_shrine()
	shrine.set_physics_process(false)  # no resting in this test
	controls.stick_zone = 1.0  # the whole screen steers, wherever the prompt is
	var at := _middle(shrine.prompt)
	_touch(at, true)
	_drag(at + Vector2(controls.stick_radius, 0))
	await _run(3)
	assert_true(_count("interact") == 1 and _count("move_right") == 0, "interacts, no steering (%s)" % counts)
	_touch(at, false)
	at += Vector2(-60, 0)
	_touch(at, true)
	_drag(at + Vector2(controls.stick_radius, 0))
	await _run(3)
	assert_true(_count("interact") == 1 and _count("move_right") == 1, "beside it: steers (%s)" % counts)
	_touch(at, false)


func test_every_prompt_in_the_world_can_be_tapped_only_on_phones() -> void:
	for touch in [true, false]:
		TouchControls.force_touch = touch
		for path in ["world/shrine", "world/chest", "world/hidden_door", "world/portal", "world/fog_gate", "npcs/npc", "npcs/villager_corin"]:
			var thing: Node = load("res://scenes/%s.tscn" % path).instantiate()
			if "once_id" in thing:
				thing.once_id = "unit_test"
			var prompt: Label = thing.get_node("Prompt")
			var words := prompt.text
			tree.root.add_child(thing)
			assert_true(prompt.is_in_group(TouchControls.PROMPTS) == touch, "%s: can be tapped = %s" % [path, touch])
			assert_true(prompt.has_theme_stylebox_override("normal") == touch, "%s: has a backing = %s" % [path, touch])
			assert_true((prompt.text == words) != touch, "%s: %s" % [path, prompt.text])
			thing.free()


func test_a_prompts_backing_fits_its_one_word() -> void:
	var shrine := await _stand_at_the_shrine()
	assert_near(shrine.prompt.size.x, shrine.prompt.get_minimum_size().x, 1.0, "no wider than the word")


# ---------- The title screen ----------

func test_the_title_hint_explains_the_controls_and_fits() -> void:
	GameState.save()  # with a save there are three menu lines: the least room
	var title: Control = load("res://scenes/ui/title_screen.tscn").instantiate()
	tree.root.add_child(title)
	await step(3)
	var hint: Label = title.get_node("Controls/TouchHint")
	for word in ["tap for a light attack", "hold for a heavy", "potion", "weapon", "Push up to talk, rest, open or climb"]:
		assert_true(hint.text.contains(word), "it says: %s" % word)
	var box: Rect2 = title.get_node("Controls").get_global_rect()
	assert_true(title.get_viewport_rect().encloses(box), "it fits on the screen (%s)" % box)
	assert_true(box.position.y >= title.quit_button.get_global_rect().end.y, "and hides no menu line")
	title.free()


func test_the_potions_make_room_for_the_talk_box() -> void:
	var corner: Control = level.hud.get_node("Corner")
	assert_true(corner.visible, "there in play")
	var scene := Node.new()
	scene.add_to_group("cutscene")
	tree.root.add_child(scene)
	await step(3)
	assert_true(not corner.visible, "gone while people talk")
	scene.free()
	await step(3)
	assert_true(corner.visible, "and back")
