class_name TouchControls
extends CanvasLayer
## On-screen controls for phones and tablets (the web build).
##
## Buttons: attack, jump, dodge and block under the right thumb, the map at the top right,
## and the weapon skill, which only shows while there is enough Focus for it. Most are
## TouchScreenButtons, a built-in Godot node: touching one presses an Input action, the same
## action a key or pad button presses, so the game can't tell a tap from a key press.
## Attack is our own: a tap is a light attack, holding it is a heavy one.
##
## Tapping things: a potion or the weapon picture on the HUD (Hud.tap_area) drinks or
## switches, and a "Talk" / "Rest" prompt in the world (made with `tappable`) interacts.
##
## Joystick: put your thumb down anywhere on the left part of the screen and
## drag. Left / right walk (push further = faster). Pushing up presses
## "interact" (talk, rest, enter), just like the Up arrow.
##
## Hidden on PCs without a touch screen, during cutscenes, and while the game is paused
## (dialogue and menus are tapped directly). With the phone held upright, a "turn sideways" notice shows
## and the game pauses until you turn it back.
## Every Level adds one (touch_controls.tscn) in its _ready().

## Tests set this to act as if the device had a touch screen.
static var force_touch := false


## True on phones and tablets (or when a test forces it).
static func touch_screen() -> bool:
	return force_touch or DisplayServer.is_touchscreen_available()


## A keyboard/pad prompt ("Up/Y  Rest") in touch words (just "Rest": you tap it) on phones.
static func prompt(text: String) -> String:
	return text.trim_prefix("Up/Y").strip_edges() if touch_screen() else text


## Makes a prompt in the world ("Up/Y  Rest") ready for phones: touch words, a dark backing
## so it looks like something to tap, and a place in the group that _tap_prompt() looks through.
## Does nothing without a touch screen.
static func tappable(label: Label) -> void:
	if not touch_screen():
		return
	var middle := label.position.x + label.get_minimum_size().x / 2.0
	label.text = prompt(label.text)
	label.reset_size()  # a label doesn't shrink by itself when its text gets shorter
	label.position.x = roundf(middle - label.get_minimum_size().x / 2.0)  # other words, same middle
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.04, 0.04, 0.06, 0.8)
	back.border_color = Color(0.62, 0.58, 0.48)
	back.set_border_width_all(1)
	back.set_corner_radius_all(3)
	back.expand_margin_left = 6.0  # "expand" draws outside the label, so the words don't move
	back.expand_margin_right = 6.0
	back.expand_margin_top = 2.0
	back.expand_margin_bottom = 2.0
	label.add_theme_stylebox_override("normal", back)
	label.add_to_group(PROMPTS)


## Show even without a touch screen (to try it on a PC, and for tests).
@export var always_show := false
## How see-through the controls are (0 = invisible, 1 = solid).
@export var opacity := 0.75
## Joystick: how far (pixels) the thumb travels from the centre for a full push.
@export var stick_radius := 24.0
## Joystick: pushes smaller than this (0..1) do nothing, so a resting thumb doesn't walk.
@export var stick_dead_zone := 0.2
## Joystick: from this push (0..1) on, you walk at full speed.
@export var stick_full_speed := 0.7
## Joystick: push up or down this far (0..1) to press Up (interact) / Down.
@export var stick_vertical := 0.6
## Joystick: touches starting in this left part of the screen (0..1) steer.
@export var stick_zone := 0.4

## Attack: holding the button this long (s) makes it a heavy attack. Shorter = a light one.
@export_range(0.05, 1.0) var hold_time := 0.15

## Every button: [name, radius in pixels, centre]. The name is also its Input action,
## except "attack" (attack_light or attack_heavy).
## The centre is measured from a screen corner: negative y = from the bottom-right,
## positive y = from the top-right. Attack sits in the corner under the right thumb with
## the others in an arc around it, far enough apart that a sliding thumb hits only one.
const BUTTONS := [
	["attack", 27.0, Vector2(-38, -42)],
	["jump", 22.0, Vector2(-104, -30)],
	["dodge", 22.0, Vector2(-87, -88)],
	["block", 22.0, Vector2(-28, -110)],
	["weapon_skill", 17.0, Vector2(-74, -140)],
	["open_map", 13.0, Vector2(-20, 20)],
]
## The buttons you press by sliding onto them too. The others need a real tap,
## so a sliding thumb never spends Focus or opens the map by accident.
const SLIDE_ONTO := ["attack", "jump", "dodge", "block"]
## What a tap on the HUD presses: Hud.tap_area name -> action. (Tapping a potion also picks it.)
const HUD_TAPS := {"weapon": "switch_weapon", "health": "drink", "mana": "drink"}
## A button feels a bit bigger than it looks: easier to hit.
const REACH := 1.15
## ...and the small map icon a lot.
const MAP_REACH := 1.5
## A thumb on the attack button must slide this much (px) past its reach to leave it, so a
## thumb trembling on the edge doesn't attack again and again.
const ATTACK_SLACK := 4.0
## How far around a prompt (px) a tap still counts.
const PROMPT_REACH := 11.0
## A tapped action stays down for this many physics steps, so every script sees it.
const TAP_STEPS := 2
## The group all tappable prompts are in.
const PROMPTS := &"touch_prompts"
const PAPER := Color(0.96, 0.93, 0.84)
const GOLD := Color(1.0, 0.8, 0.3)
## Where the joystick rests when no thumb is on it (from the bottom-left corner).
const STICK_HOME := Vector2(60, -60)

var _pad: Node2D  # holds the buttons and the joystick: hidden = none of them work
var _stick_view: Node2D
var _notice: Control
var _buttons := {}  # name -> its node
## Every finger on the screen: its number -> is it on the attack button?
var _fingers := {}
var _attack_finger := -1  # which finger holds the attack button (-1 = none)
var _attack_time := 0.0  # for how long; from hold_time on, the heavy attack has been made
var _tapped := {}  # actions pressed by a tap: action -> physics steps left until we let go
var _stick_finger := -1  # which finger steers (-1 = none)
var _stick_centre := Vector2.ZERO
var _stick := Vector2.ZERO  # the push, -1..1 on each axis
var _parked_finger := -1  # it was steering when a scene or menu hid the controls (-1 = none)
var _up_spent := false  # that finger was pushing up all along: that is no new "interact"
var _held := {}  # actions the joystick is pressing: action -> strength
var _paused_by_notice := false


func _ready() -> void:
	layer = 20  # above the HUD and the dialogue box
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps checking while paused, to hide itself
	_pad = Node2D.new()
	_pad.modulate.a = opacity
	_pad.visible = false  # _update_visibility() turns it on when there's a touch screen
	add_child(_pad)
	_stick_view = Node2D.new()
	_stick_view.draw.connect(_draw_stick)
	_pad.add_child(_stick_view)
	for b in BUTTONS:
		_buttons[b[0]] = _make_button(b[0], b[1])
	_notice = _make_notice()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_update_visibility()


func _process(_delta: float) -> void:
	_update_visibility()


func _physics_process(_delta: float) -> void:
	for action in _tapped.keys():
		_tapped[action] -= 1
		if _tapped[action] <= 0:
			_tapped.erase(action)
			if not _held.has(action):  # the joystick may still be holding it
				Input.action_release(action)
	if _attack_finger != -1 and _attack_time < hold_time:
		_attack_time += 1.0 / Engine.physics_ticks_per_second  # real time: a landed hit freezes delta for a moment
		if _attack_time >= hold_time:
			_tap_action("attack_heavy")


## Touch screen (or forced), not paused and no cutscene = controls on.
## Upright phone = notice instead, and the game waits (paused) behind it.
func _update_visibility() -> void:
	var touch := always_show or touch_screen()
	var size := _screen()
	var upright := touch and size.y > size.x
	if upright and not _notice.visible and not get_tree().paused:
		get_tree().paused = true
		_paused_by_notice = true
	elif not upright and _paused_by_notice:
		get_tree().paused = false
		_paused_by_notice = false
	_notice.visible = upright
	var in_cutscene := get_tree().get_first_node_in_group("cutscene") != null
	var on := touch and not get_tree().paused and not in_cutscene
	if _pad.visible and not on:
		release_all()  # nothing stays held down behind a menu
	if on and not _pad.visible and _parked_finger != -1:
		# The thumb never left: it steers again, from its next movement on. (Not before: it
		# may have moved while the map was open, and the map keeps those movements to itself.)
		_stick_finger = _parked_finger
		_parked_finger = -1
		_up_spent = true
	_pad.visible = on
	if touch and _level():  # the talk box needs the room, and a tap there reads on
		_level().hud.get_node("Corner").visible = not in_cutscene
	_buttons["weapon_skill"].visible = _can_use_skill()  # hiding it while pressed lets go of it


## Enough Focus for the skill of the weapon in hand?
func _can_use_skill() -> bool:
	var level := _level()
	return level != null and level.player.focus.current >= level.player.weapon().skill_focus_cost


## The level we belong to (null in tests that add only the controls). Don't write the class
## names Level or CutsceneDirector in this script: the level's script loads this scene, so
## naming it here makes a loop, and the game fails to load when the title screen comes first.
func _level() -> Node:
	return get_parent() if "hud" in get_parent() else null


## The game's screen size. Wider than 480 on wide phones (stretch aspect "expand").
func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


## Leaving (the level reloads after resting or dying): let go of everything,
## or a thumb that was on the stick would hold its action down forever.
func _exit_tree() -> void:
	release_all()
	if _paused_by_notice:
		get_tree().paused = false


## Lets go of everything the controls are holding down. An attack button held
## at that moment is forgotten: it makes no attack.
func release_all() -> void:
	if _stick_finger != -1:
		_parked_finger = _stick_finger
	_stick_finger = -1
	_set_stick(Vector2.ZERO)
	_attack_finger = -1
	_buttons["attack"].queue_redraw()
	for action in _tapped:
		Input.action_release(action)
	_tapped.clear()
	for b in _buttons.values():
		if b is TouchScreenButton and b.is_pressed():
			Input.action_release(b.action)


# ---------- For tests and other scripts: where the buttons are ----------

func button_centre(button_name: String) -> Vector2:
	return _buttons[button_name].position


func button_radius(button_name: String) -> float:
	return BUTTONS.filter(func(b): return b[0] == button_name)[0][1]


func is_button_shown(button_name: String) -> bool:
	return _buttons.has(button_name) and _buttons[button_name].is_visible_in_tree()


# ---------- Fingers ----------

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_finger_down(event.index, event.position)
		else:
			_finger_up(event.index, event.canceled)
	elif event is InputEventScreenDrag:
		_finger_moved(event.index, event.position)


## A finger does one thing, the first that fits: a button, the HUD, a prompt, or the joystick.
func _finger_down(finger: int, at: Vector2) -> void:
	_fingers[finger] = _on_attack(at, 0.0)
	if not _pad.visible:
		return
	if _fingers[finger]:
		_start_attack(finger)
	elif _on_other_button(at) or _tap_hud(at) or _tap_prompt(at):
		pass
	elif _stick_finger == -1 and at.x < _screen().x * stick_zone:
		_stick_finger = finger
		_parked_finger = -1
		_up_spent = false
		_stick_centre = at  # the stick appears under your thumb
		_set_stick(Vector2.ZERO)


## `canceled`: the phone took the touch away (a system swipe), the player didn't finish it.
func _finger_up(finger: int, canceled := false) -> void:
	_fingers.erase(finger)
	if canceled and finger == _attack_finger:
		_attack_finger = -1
		_buttons["attack"].queue_redraw()
	_end_attack(finger)
	if finger == _parked_finger:
		_parked_finger = -1
	if finger == _stick_finger:
		_stick_finger = -1
		_set_stick(Vector2.ZERO)


func _finger_moved(finger: int, at: Vector2) -> void:
	if finger == _stick_finger:
		_set_stick((at - _stick_centre) / stick_radius)
		return
	if not _fingers.has(finger):
		return  # it was already down before this level loaded
	# Sliding onto the attack button presses it, sliding off lets go. Followed behind menus
	# too: a finger that is still on the button when the game goes on must not attack.
	var was_on: bool = _fingers[finger]
	_fingers[finger] = _on_attack(at, ATTACK_SLACK if was_on else 0.0)
	if _fingers[finger] and not was_on and _pad.visible:
		_start_attack(finger)
	elif was_on and not _fingers[finger]:
		_end_attack(finger)


func _on_attack(at: Vector2, slack: float) -> bool:
	return at.distance_to(button_centre("attack")) <= button_radius("attack") * REACH + slack


func _on_other_button(at: Vector2) -> bool:
	return BUTTONS.any(func(b): return is_button_shown(b[0]) and at.distance_to(button_centre(b[0])) <= b[1] * _reach(b[0]))


func _reach(button_name: String) -> float:
	return MAP_REACH if button_name == "open_map" else REACH


## A second finger on the button does nothing until the first one is gone and it presses anew.
func _start_attack(finger: int) -> void:
	if _attack_finger == -1:
		_attack_finger = finger
		_attack_time = 0.0
		_buttons["attack"].queue_redraw()


## Let go early = a light attack. After hold_time the heavy one has already been made.
func _end_attack(finger: int) -> void:
	if finger != _attack_finger:
		return
	_attack_finger = -1
	_buttons["attack"].queue_redraw()
	if _attack_time < hold_time:
		_tap_action("attack_light")


## Tapping a potion picks and drinks it, tapping the weapon switches to the next one.
func _tap_hud(at: Vector2) -> bool:
	var level := _level()
	if level == null:
		return false
	for what in HUD_TAPS:
		if level.hud.tap_area(what).has_point(at):
			if what in GameState.POTIONS:
				GameState.selected_potion = what
				GameState.changed.emit()
			level.hud.show_tap(what)
			_tap_action(HUD_TAPS[what])
			return true
	return false


## Tapping a prompt ("Talk", "Rest"...) is the same as pushing the stick up.
func _tap_prompt(at: Vector2) -> bool:
	for label: Label in get_tree().get_nodes_in_group(PROMPTS):
		if label.is_visible_in_tree():
			var box := label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, label.size)
			if box.grow(PROMPT_REACH).has_point(at):
				_tap_action("interact")
				return true
	return false


## Presses `action` for a moment, like a quick tap on a key.
func _tap_action(action: String) -> void:
	if Input.is_action_pressed(action):
		Input.action_release(action)  # still down (the last tap, the joystick): this is a new press
	Input.action_press(action)
	_tapped[action] = TAP_STEPS


## The joystick's current push (-1..1 on each axis). For tests.
func stick() -> Vector2:
	return _stick


func _set_stick(push: Vector2) -> void:
	_stick = push.limit_length(1.0)
	# Left/right: nothing inside the dead zone, full speed from stick_full_speed.
	var speed := clampf((absf(_stick.x) - stick_dead_zone) / (stick_full_speed - stick_dead_zone), 0.0, 1.0)
	_hold("move_right", speed if _stick.x > 0 else 0.0)
	_hold("move_left", speed if _stick.x < 0 else 0.0)
	# Up only when the push is mostly upward, so walking with a slightly raised
	# thumb doesn't rest at a shrine or start a conversation.
	var up := 1.0 if _stick.y < -stick_vertical and -_stick.y > absf(_stick.x) else 0.0
	_hold("move_up", up)
	if up == 0.0:
		_up_spent = false
	_hold("interact", 0.0 if _up_spent else up)
	_hold("move_down", 1.0 if _stick.y > stick_vertical else 0.0)
	_stick_view.queue_redraw()


## Presses `action` with `strength` (0 = let go). Only touches actions the
## joystick pressed itself, so it never lets go of a key you're holding.
func _hold(action: String, strength: float) -> void:
	if strength > 0.0:
		if _held.get(action, 0.0) != strength:
			Input.action_press(action, strength)
			_held[action] = strength
	elif _held.has(action):
		Input.action_release(action)
		_held.erase(action)


## A button's position is its centre. The attack button is only a picture (see _finger_down).
func _make_button(button_name: String, radius: float) -> Node2D:
	var b := Node2D.new()
	if button_name != "attack":
		var tap := TouchScreenButton.new()
		tap.action = button_name
		tap.passby_press = button_name in SLIDE_ONTO
		var hit := CircleShape2D.new()
		hit.radius = radius * _reach(button_name)
		tap.shape = hit
		tap.shape_centered = false  # the circle's middle is the button's position
		tap.pressed.connect(tap.queue_redraw)
		tap.released.connect(tap.queue_redraw)
		b.free()
		b = tap
	b.name = button_name
	b.draw.connect(_draw_button.bind(b, button_name, radius))
	_pad.add_child(b)
	return b


func _make_notice() -> Control:
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.text = "Turn your phone sideways to play"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(label)
	add_child(bg)
	return bg


## Puts each button at its corner. Runs again when the screen size changes.
func _layout() -> void:
	var size := _screen()
	for b in BUTTONS:
		var at: Vector2 = b[2]
		_buttons[b[0]].position = Vector2(size.x + at.x, at.y if at.y > 0 else size.y + at.y)
	_stick_view.queue_redraw()


## The joystick: a ring where your thumb went down, and a knob that follows it.
## Dimmer, at its home spot, when no thumb is on it.
func _draw_stick() -> void:
	var centre := _stick_centre if _stick_finger != -1 else Vector2(STICK_HOME.x, _screen().y + STICK_HOME.y)
	var alpha := 1.0 if _stick_finger != -1 else 0.6
	_stick_view.draw_arc(centre, stick_radius, 0, TAU, 32, Color(1, 1, 1, alpha), 1.5)
	_stick_view.draw_circle(centre + _stick * stick_radius, 9.0, Color(1, 1, 1, 0.5 * alpha))


## A dark see-through disc with a bright rim, and a picture on it. Pressed: the disc lights up.
func _draw_button(b: Node2D, button_name: String, radius: float) -> void:
	var down: bool = b.is_pressed() if b is TouchScreenButton else _attack_finger != -1
	var ink := GOLD if button_name == "weapon_skill" else PAPER
	b.draw_circle(Vector2.ZERO, radius, Color(ink, 0.8) if down else Color(0.05, 0.05, 0.08, 0.5))
	b.draw_arc(Vector2.ZERO, radius - 0.75, 0, TAU, 40, ink, 1.5, true)
	if down:
		ink = Color(0.1, 0.1, 0.13)  # a dark picture on the lit disc
	# The pictures are drawn as if every button had radius 20.
	b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * radius / 20.0)
	match button_name:
		"attack":  # a sword, point up to the right
			b.draw_set_transform(Vector2.ZERO, PI / 4, Vector2.ONE * radius / 20.0)
			b.draw_colored_polygon([Vector2(-2.2, 4), Vector2(-2.2, -11), Vector2(0, -15), Vector2(2.2, -11), Vector2(2.2, 4)], ink)
			b.draw_line(Vector2(0, 2), Vector2(0, -11), Color(0.4, 0.38, 0.34), 0.8)
			b.draw_line(Vector2(-6, 5), Vector2(6, 5), ink, 2.4)
			b.draw_line(Vector2(0, 6), Vector2(0, 12), ink, 2.4)
			b.draw_circle(Vector2(0, 13), 1.9, ink)
		"jump":  # a fat arrow up
			b.draw_colored_polygon([Vector2(0, -12), Vector2(10, -1), Vector2(4, -1), Vector2(4, 10), Vector2(-4, 10), Vector2(-4, -1), Vector2(-10, -1)], ink)
		"dodge":  # an arrow rolling round
			b.draw_arc(Vector2.ZERO, 8.5, -PI * 0.1, PI * 1.45, 28, ink, 3.2)
			b.draw_colored_polygon([Vector2(-3, -14.5), Vector2(-1.5, -2.5), Vector2(6.5, -8.5)], ink)
		"block":  # a shield, one half darker
			var shield := [Vector2(0, -12), Vector2(9.5, -8.5), Vector2(8.5, 3), Vector2(0, 12), Vector2(-8.5, 3), Vector2(-9.5, -8.5)]
			b.draw_colored_polygon(shield, ink)
			b.draw_colored_polygon([Vector2(0, -9.5), Vector2(7.3, -6.8), Vector2(6.5, 2), Vector2(0, 9)], Color(0.4, 0.38, 0.34))
		"weapon_skill":  # a star
			var star := []
			for i in 10:
				star.append(Vector2.UP.rotated(i * PI / 5.0) * (13.0 if i % 2 == 0 else 5.5))
			b.draw_colored_polygon(star, ink)
		"open_map":  # a folded map with a cross on it
			b.draw_colored_polygon([Vector2(-12, -8), Vector2(-4, -11), Vector2(-4, 8), Vector2(-12, 11)], ink)
			b.draw_colored_polygon([Vector2(-4, -11), Vector2(4, -8), Vector2(4, 11), Vector2(-4, 8)], Color(0.62, 0.58, 0.48))
			b.draw_colored_polygon([Vector2(4, -8), Vector2(12, -11), Vector2(12, 8), Vector2(4, 11)], ink)
	b.draw_set_transform(Vector2.ZERO)
