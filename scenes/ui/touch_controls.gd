class_name TouchControls
extends CanvasLayer
## On-screen controls for phones and tablets (the web build).
##
## Buttons: each is a TouchScreenButton, a built-in Godot node. Touching it
## presses an Input action, the same action a key or pad button presses, so the
## game can't tell a tap from a key press.
##
## Joystick: put your thumb down anywhere on the left part of the screen and
## drag. Left / right walk (push further = faster). Pushing up presses
## "interact" (talk, rest, enter), just like the Up arrow.
##
## Hidden on PCs without a touch screen and while the game is paused (menus are
## tapped directly). With the phone held upright, a "turn sideways" notice shows
## and the game pauses until you turn it back.
## Every Level adds one (touch_controls.tscn) in its _ready().

## Tests set this to act as if the device had a touch screen.
static var force_touch := false


## True on phones and tablets (or when a test forces it).
static func touch_screen() -> bool:
	return force_touch or DisplayServer.is_touchscreen_available()


## A keyboard/pad prompt ("Up/Y  Rest") in touch words ("Stick up  Rest") on phones.
static func prompt(text: String) -> String:
	return text.replace("Up/Y", "Stick up") if touch_screen() else text


## Show even without a touch screen (to try it on a PC, and for tests).
@export var always_show := false
## How see-through the controls are (0 = invisible, 1 = solid).
@export var opacity := 0.5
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

## Every button: [action, text, radius in pixels, centre].
## The centre is measured from a screen corner: negative y = from the bottom-right,
## positive y = from the top-right. Big four in a diamond under the right thumb,
## smaller ones above them and along the top.
const BUTTONS := [
	["attack_light", "ATK", 19.0, Vector2(-62, -98)],
	["block", "BLK", 19.0, Vector2(-100, -60)],
	["dodge", "DGE", 19.0, Vector2(-24, -60)],
	["jump", "JMP", 19.0, Vector2(-62, -22)],
	["attack_heavy", "HVY", 15.0, Vector2(-106, -114)],
	["weapon_skill", "SKL", 15.0, Vector2(-18, -114)],
	["switch_weapon", "WPN", 15.0, Vector2(-90, 18)],
	["swap_potion", "SWP", 15.0, Vector2(-56, 18)],
	["drink", "DRK", 15.0, Vector2(-22, 18)],
	["open_map", "MAP", 15.0, Vector2(-22, 52)],
]
## Where the joystick rests when no thumb is on it (from the bottom-left corner).
const STICK_HOME := Vector2(60, -60)

var _pad: Node2D  # holds the buttons and the joystick: hidden = none of them work
var _stick_view: Node2D
var _notice: Control
var _buttons: Array[TouchScreenButton] = []
var _stick_finger := -1  # which finger steers (-1 = none)
var _stick_centre := Vector2.ZERO
var _stick := Vector2.ZERO  # the push, -1..1 on each axis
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
		_buttons.append(_make_button(b[0], b[1], b[2]))
	_notice = _make_notice()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_update_visibility()


func _process(_delta: float) -> void:
	_update_visibility()


## Touch screen (or forced) and not paused = controls on.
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
	var on := touch and not get_tree().paused
	if _pad.visible and not on:
		release_all()  # nothing stays held down behind a menu
	_pad.visible = on


## The game's screen size. Wider than 480 on wide phones (stretch aspect "expand").
func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


## Leaving (the level reloads after resting or dying): let go of everything,
## or a thumb that was on the stick would hold its action down forever.
func _exit_tree() -> void:
	release_all()
	if _paused_by_notice:
		get_tree().paused = false


## Lets go of everything the controls are holding down.
func release_all() -> void:
	_stick_finger = -1
	_set_stick(Vector2.ZERO)
	for b in _buttons:
		if b.is_pressed():
			Input.action_release(b.action)


func _input(event: InputEvent) -> void:
	if not _pad.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _stick_finger == -1 and event.position.x < _screen().x * stick_zone:
			_stick_finger = event.index
			_stick_centre = event.position  # the stick appears under your thumb
			_set_stick(Vector2.ZERO)
		elif not event.pressed and event.index == _stick_finger:
			_stick_finger = -1
			_set_stick(Vector2.ZERO)
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_set_stick((event.position - _stick_centre) / stick_radius)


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
	_hold("interact", up)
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


func _make_button(action: String, text: String, radius: float) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.name = action
	b.action = action
	# Big four: sliding your thumb onto one presses it (quick switches mid-fight).
	# Small ones need a real tap, so a sliding thumb never drinks or swaps by accident.
	b.passby_press = radius >= 19.0
	b.texture_normal = _circle(radius, 0.35)
	b.texture_pressed = _circle(radius, 0.8)
	var hit := CircleShape2D.new()
	hit.radius = radius * 1.15  # a little bigger than it looks: easier to hit
	b.shape = hit
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(radius, radius) * 2
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(label)
	_pad.add_child(b)
	return b


## A round button picture: a see-through disc with a bright rim. No art file needed.
func _circle(radius: float, fill: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.82, 0.88, 0.97, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, fill), Color(1, 1, 1, fill), Color(1, 1, 1, 0.9),
			Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)  # the gradient's end = the circle's edge
	t.width = int(radius * 2)
	t.height = int(radius * 2)
	return t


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
	for i in BUTTONS.size():
		var radius: float = BUTTONS[i][2]
		var at: Vector2 = BUTTONS[i][3]
		var centre := Vector2(size.x + at.x, at.y if at.y > 0 else size.y + at.y)
		_buttons[i].position = centre - Vector2(radius, radius)  # the picture's top-left corner
	_stick_view.queue_redraw()


## The joystick: a ring where your thumb went down, and a knob that follows it.
## Dimmer, at its home spot, when no thumb is on it.
func _draw_stick() -> void:
	var centre := _stick_centre if _stick_finger != -1 else Vector2(STICK_HOME.x, _screen().y + STICK_HOME.y)
	var alpha := 1.0 if _stick_finger != -1 else 0.6
	_stick_view.draw_arc(centre, stick_radius, 0, TAU, 32, Color(1, 1, 1, alpha), 1.5)
	_stick_view.draw_circle(centre + _stick * stick_radius, 9.0, Color(1, 1, 1, 0.5 * alpha))
