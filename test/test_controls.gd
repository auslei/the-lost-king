extends TestCase
## The control layout (Hollow Knight style keyboard, no mouse; controller Y = interact).
## Guards against a key or button being lost or doubled up when the Input Map is edited.

const GAMEPLAY := ["move_left", "move_right", "move_up", "move_down", "jump", "dodge",
		"attack_light", "attack_heavy", "block", "weapon_skill", "switch_weapon", "drink", "swap_potion", "interact", "pause", "open_map"]


func _keys(action: String) -> Array:
	if not InputMap.has_action(action):
		return []
	return InputMap.action_get_events(action).filter(func(e): return e is InputEventKey).map(func(e): return e.physical_keycode)


func _pad_buttons(action: String) -> Array:
	if not InputMap.has_action(action):
		return []
	return InputMap.action_get_events(action).filter(func(e): return e is InputEventJoypadButton).map(func(e): return e.button_index)


func test_no_mouse_buttons() -> void:
	for a in GAMEPLAY:
		assert_true(InputMap.has_action(a), "there is a %s action" % a)
		for e in (InputMap.action_get_events(a) if InputMap.has_action(a) else []):
			assert_true(not e is InputEventMouseButton, "%s has no mouse button" % a)


func test_hollow_knight_keys() -> void:
	var expect := {"jump": KEY_Z, "attack_light": KEY_X, "dodge": KEY_C, "drink": KEY_A, "swap_potion": KEY_W,
			"attack_heavy": KEY_S, "block": KEY_D, "weapon_skill": KEY_F, "move_left": KEY_LEFT,
			"move_right": KEY_RIGHT, "interact": KEY_UP}
	for a in expect:
		assert_true(expect[a] in _keys(a), "%s on %s" % [a, OS.get_keycode_string(expect[a])])
	assert_true(KEY_TAB in _keys("open_map"), "Tab = map")
	assert_true(KEY_Q in _keys("switch_weapon") and KEY_Q in _keys("map_page"), "Q switches weapon, and the page on the map")
	assert_true(KEY_E in _keys("interact"), "E still works for interact")


func test_controller_y_interacts_and_is_used_once() -> void:
	assert_true(JOY_BUTTON_Y in _pad_buttons("interact"), "Y = talk / rest / enter")
	assert_true(JOY_BUTTON_X in _pad_buttons("drink"), "X = drink")
	assert_true(JOY_BUTTON_DPAD_DOWN in _pad_buttons("swap_potion"), "d-pad down = swap potion")
	assert_true(JOY_BUTTON_BACK in _pad_buttons("open_map"), "Select = map")
	assert_true(JOY_BUTTON_RIGHT_STICK in _pad_buttons("switch_weapon"), "right-stick click = switch weapon")
	var owner := {}
	for a in GAMEPLAY:
		for b in _pad_buttons(a):
			assert_true(not owner.has(b), "pad button %d used by both %s and %s" % [b, owner.get(b, ""), a])
			owner[b] = a
	var skill_on_lt := InputMap.action_get_events("weapon_skill").any(
			func(e): return e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_LEFT)
	assert_true(skill_on_lt, "weapon skill on LT")


func test_menus_a_selects_b_goes_back() -> void:
	assert_true(JOY_BUTTON_A in _pad_buttons("ui_accept"), "pad A selects in menus")
	assert_true(JOY_BUTTON_B in _pad_buttons("ui_cancel"), "pad B goes back in menus")
	assert_true(KEY_ENTER in _keys("ui_accept") and KEY_SPACE in _keys("ui_accept"), "Enter / Space still select")
	assert_true(KEY_ESCAPE in _keys("ui_cancel"), "Esc still goes back")


func test_every_gameplay_action_has_a_touch_control() -> void:
	var buttons := TouchControls.BUTTONS.map(func(b): return b[0])
	var on_stick := ["move_left", "move_right", "move_up", "move_down", "interact"]
	var on_attack := ["attack_light", "attack_heavy"] if "attack" in buttons else []  # tap or hold
	var tapped: Array = TouchControls.HUD_TAPS.values()
	if GameState.POTIONS.all(func(k): return k in TouchControls.HUD_TAPS):
		tapped.append("swap_potion")  # each potion has its own tap area, so there is nothing to swap
	for a in GAMEPLAY:
		if a == "pause":
			continue  # unused for now
		assert_true(a in buttons or a in on_stick or a in on_attack or a in tapped, "%s can be done on a phone" % a)
