extends TestCase
## Acceptance tests for docs/completed/phone-buttons-20261225.md: four buttons, the rest by tapping
## what is on the screen. Touches are faked with Viewport.push_input, in game-screen pixels.
## (Developers: read-only. Only the Orchestrator changes this file, with the plan.)

const ARENA := "res://scenes/levels/arena.tscn"
const MAIN := ["attack", "jump", "dodge", "block"]
const ACTIONS := ["attack_light", "attack_heavy", "jump", "dodge", "block", "weapon_skill", "open_map", "drink", "switch_weapon", "interact", "move_up"]

var level: Level
var controls: TouchControls
var _old_size: Vector2i


func before_each() -> void:
	_old_size = tree.root.size
	tree.root.size = Vector2i(960, 540)  # without a window, tests would get a square screen
	GameState.set_flag("intro_seen")
	TouchControls.force_touch = true
	level = load(ARENA).instantiate()
	tree.root.add_child(level)
	await step(3)
	for e in level.get_children():
		if e is Enemy:
			e.queue_free()
	controls = level.get_children().filter(func(c): return c is TouchControls)[0]
	await step(20)


func after_each() -> void:
	tree.root.size = _old_size
	if is_instance_valid(controls):
		controls.release_all()
	tree.paused = false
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


func _tap(at: Vector2, frames := 3) -> void:
	_touch(at, true)
	await step(frames)
	_touch(at, false)


## Which of the two attacks started in the next `frames` frames.
func _attacks(frames: int) -> Array[String]:
	var seen: Array[String] = []
	for i in frames:
		for a in ["attack_light", "attack_heavy"]:
			if Input.is_action_just_pressed(a) and not a in seen:
				seen.append(a)
		await step(1)
	return seen


func test_only_four_buttons_and_the_map_are_always_there() -> void:
	level.player.focus.current = 0.0
	await step(3)
	for b in MAIN + ["open_map"]:
		assert_true(controls.is_button_shown(b), "%s is there" % b)
	assert_true(not controls.is_button_shown("weapon_skill"), "no skill button without Focus")
	for old in ["attack_heavy", "drink", "swap_potion", "switch_weapon"]:
		assert_true(not controls.is_button_shown(old), "no button for %s any more" % old)
	for b in MAIN:
		assert_true(controls.button_radius(b) > 19.0, "%s is bigger than before" % b)
	assert_true(controls.button_radius("attack") >= controls.button_radius("jump"), "attack is the biggest")


func test_the_skill_button_comes_and_goes_with_focus_and_moves_nothing() -> void:
	var p := level.player
	p.focus.current = 0.0
	await step(3)
	var before := {}
	for b in MAIN:
		before[b] = controls.button_centre(b)
	p.focus.current = p.focus.max_focus
	await step(3)
	assert_true(controls.is_button_shown("weapon_skill"), "enough Focus: there it is")
	for b in MAIN:
		assert_true(controls.button_centre(b) == before[b], "%s stays put" % b)
	_touch(controls.button_centre("weapon_skill"), true)
	await step(3)
	assert_true(p.machine.is_in(&"Skill"), "tapping it uses the skill")
	_touch(controls.button_centre("weapon_skill"), false)


func test_everything_fits_and_nothing_overlaps() -> void:
	level.player.focus.current = level.player.focus.max_focus
	await step(3)
	var names := MAIN + ["weapon_skill", "open_map"]
	var screen := Rect2(Vector2.ZERO, tree.root.get_visible_rect().size)
	assert_true(screen.size == Vector2(480, 270), "on the smallest screen")
	var money: Control = level.hud.get_node("Wallet")
	for i in names.size():
		var c: Vector2 = controls.button_centre(names[i])
		var r: float = controls.button_radius(names[i])
		var box := Rect2(c - Vector2(r, r), Vector2(r, r) * 2)
		assert_true(screen.encloses(box), "%s is fully on screen" % names[i])
		assert_true(not box.intersects(money.get_global_rect()), "%s is clear of the money" % names[i])
		for what in ["weapon", "health", "mana"]:
			assert_true(not box.intersects(level.hud.tap_area(what)), "%s is clear of the %s" % [names[i], what])
		for j in range(i + 1, names.size()):
			assert_true(c.distance_to(controls.button_centre(names[j])) >= r + controls.button_radius(names[j]), "%s and %s don't overlap" % [names[i], names[j]])
	var areas := ["weapon", "health", "mana"]
	for i in areas.size():
		var a: Rect2 = level.hud.tap_area(areas[i])
		assert_true(a.size.x >= 28.0 and a.size.y >= 28.0, "%s is big enough to tap (%s)" % [areas[i], a.size])
		assert_true(screen.encloses(a), "%s is on screen" % areas[i])
		for j in range(i + 1, areas.size()):
			assert_true(not a.intersects(level.hud.tap_area(areas[j])), "%s and %s don't overlap" % [areas[i], areas[j]])


func test_a_tap_is_a_light_attack() -> void:
	var at: Vector2 = controls.button_centre("attack")
	_touch(at, true)
	await step(4)
	_touch(at, false)
	var seen := await _attacks(20)
	assert_true(seen.size() == 1 and seen[0] == "attack_light", "one light attack (%s)" % [seen])


func test_holding_is_one_heavy_attack_that_starts_while_the_thumb_is_down() -> void:
	var at: Vector2 = controls.button_centre("attack")
	_touch(at, true)
	var seen := await _attacks(int(controls.hold_time * 60.0) + 6)
	assert_true(seen.size() == 1 and seen[0] == "attack_heavy", "a heavy attack before letting go (%s)" % [seen])
	await step(40)
	_touch(at, false)
	seen = await _attacks(20)
	assert_true(seen.is_empty(), "and nothing more on letting go (%s)" % [seen])


func test_quick_taps_make_a_combo_of_light_attacks() -> void:
	var at: Vector2 = controls.button_centre("attack")
	var lights := 0
	for tap in 3:
		_touch(at, true, 1)
		for i in 4:
			lights += int(Input.is_action_just_pressed("attack_light"))
			await step(1)
		_touch(at, false, 1)
		for i in 8:
			lights += int(Input.is_action_just_pressed("attack_light"))
			assert_true(not Input.is_action_just_pressed("attack_heavy"), "no heavy one")
			await step(1)
	assert_true(lights == 3, "three taps, three attacks (%d)" % lights)


func test_tapping_a_potion_drinks_that_kind() -> void:
	var p := level.player
	for kind in ["mana", "health"]:
		GameState.refill_potions()
		p.health.current = 30.0
		p.focus.current = 0.0
		var had: int = GameState.potions[kind]
		await _tap(level.hud.tap_area(kind).get_center())
		await step(3)
		assert_true(p.machine.is_in(&"Drink"), "he drinks")
		assert_true(GameState.potions[kind] == had - 1, "a %s potion" % kind)
		await step(60)
		assert_true(p.focus.current > 0.0 if kind == "mana" else p.health.current > 30.0, "the %s potion worked" % kind)


func test_tapping_the_weapon_switches_it() -> void:
	carry_all_weapons()
	await step(2)
	var before := level.player.weapon()
	await _tap(level.hud.tap_area("weapon").get_center())
	await step(3)
	assert_true(level.player.weapon() != before, "another weapon in hand")


func test_tapping_the_prompt_rests_at_a_shrine() -> void:
	var shrine: Shrine = level.get_children().filter(func(c): return c is Shrine)[0]
	level.player.global_position = shrine.global_position
	await step(15)
	assert_true(shrine.prompt.is_visible_in_tree(), "the prompt shows")
	var at: Vector2 = shrine.prompt.get_global_transform_with_canvas() * (shrine.prompt.size / 2.0)
	var asked := false
	_touch(at, true, 1)
	for i in 6:
		asked = asked or Input.is_action_just_pressed("interact")
		await step(1)
	_touch(at, false, 1)
	await step(3)
	assert_true(asked or tree.paused, "tapping it is the same as pushing up")
	assert_true(not Input.is_action_pressed("interact"), "and nothing stays held")


func test_without_a_touch_screen_nothing_changes() -> void:
	TouchControls.force_touch = false
	level.queue_free()
	await step(2)
	level = load(ARENA).instantiate()
	tree.root.add_child(level)
	await step(3)
	for what in ["weapon", "health", "mana"]:
		assert_true(not level.hud.tap_area(what).has_area(), "no tap area for the %s" % what)
	assert_true(level.hud.get_node("Corner").position.y > 200.0, "the weapon slot is in the bottom corner")
