class_name TitleScreen
extends Control
## The first screen: title, menu and the control list.
## With a save file: Continue / New Game / Quit. Without one: Start / Quit.
## New Game over an existing save asks first, because it wipes your progress.
## Everything is reachable with keyboard or controller (arrows / d-pad + Enter / Space / Z / A).

## The level Continue / Start / New Game opens.
@export_file("*.tscn") var first_level := "res://scenes/levels/cemetery.tscn"
## Music while the title is up (it crossfades into the level's own track).
@export var music: AudioStream

## Set when a button sends you into the game (tests check this; the scene only
## really changes when the title is the running scene).
var started := false
## The browser just said no to full screen.
var _refused := false
## We asked for full screen and it has not happened yet.
var _asked := false

@onready var continue_button: Button = %ContinueButton
@onready var new_game_button: Button = %NewGameButton
## Tests set this to "button", "tip" or "none"; "" = find out from the device.
static var force_offer := ""

@onready var full_screen_button: Button = %FullScreenButton
@onready var quit_button: Button = %QuitButton
@onready var menu: Control = %Menu
@onready var confirm: Control = %Confirm
@onready var yes_button: Button = %YesButton
@onready var no_button: Button = %NoButton


func _ready() -> void:
	var has_save := FileAccess.file_exists(GameState.save_path)
	continue_button.visible = has_save
	new_game_button.text = "New Game" if has_save else "Start"
	continue_button.pressed.connect(_continue)
	new_game_button.pressed.connect(_on_new_game)
	quit_button.pressed.connect(func(): get_tree().quit())
	yes_button.pressed.connect(_new_game)
	no_button.pressed.connect(_close_confirm)
	confirm.visible = false
	if TouchControls.touch_screen():  # phone: the keyboard list is no use, tell about thumbs instead
		$Controls/List.visible = false
		var hint := Label.new()
		hint.name = "TouchHint"
		hint.text = "Left thumb: drag to move. Push up to talk, rest, open or climb.\nSword button: tap for a light attack, hold for a heavy one.\nTap a potion to drink it. Tap your weapon to switch.\nTap a sign like Talk or Rest to use it."
		hint.add_theme_font_size_override("font_size", 10)  # small enough to stay clear of the menu
		hint.add_theme_constant_override("line_spacing", 0)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		$Controls.add_child(hint)
	_offer_full_screen()
	# Four rows must fit above the controls: no empty space around the words. On a phone
	# there is more room, and a thumb needs it.
	menu.add_theme_constant_override("separation", 8 if TouchControls.touch_screen() else 3)
	for b in [continue_button, new_game_button, full_screen_button, quit_button]:
		for look in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(look, StyleBoxEmpty.new())
	(continue_button if has_save else new_game_button).grab_focus()
	for b in [continue_button, new_game_button, full_screen_button, quit_button, yes_button, no_button]:
		Sfx.wire_button(b)  # after the first grab_focus, so opening the menu is silent
	if music:
		Music.play(self, music)


## Z also presses the focused button (Hollow Knight habit). Enter / Space / pad A
## are "ui_accept", which the button already handles itself — skip those, or one
## press would count twice.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") and not event.is_action("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused and focused.is_visible_in_tree():
			# Mark it handled *before* pressing: pressing can start the game, which
			# takes this screen out of the tree (then get_viewport() is null).
			get_viewport().set_input_as_handled()
			focused.pressed.emit()
	elif event.is_action_pressed("ui_cancel") and confirm.visible:
		_close_confirm()
		get_viewport().set_input_as_handled()


# ---------- Full screen ----------

## What this device gets: a "button", a "tip" (add to home screen) or "none".
## `web` = in a browser, `can` = that browser allows full screen, `installed` = opened from
## the home screen, where there are no browser bars to get rid of.
static func full_screen_offer(web: bool, can: bool, installed: bool, touch: bool) -> String:
	if not web:
		return "button"
	if installed:
		return "none"
	if can:
		return "button"
	return "tip" if touch else "none"


func _offer_full_screen() -> void:
	var offer := force_offer
	if offer == "":
		var web := OS.has_feature("web")
		offer = full_screen_offer(web,
				web and bool(JavaScriptBridge.eval("!!document.fullscreenEnabled")),
				web and bool(JavaScriptBridge.eval("!!navigator.standalone || (!document.fullscreenElement && matchMedia('(pointer: coarse) and (display-mode: fullscreen), (pointer: coarse) and (display-mode: standalone)').matches)")),
				TouchControls.touch_screen())
	full_screen_button.visible = offer == "button"
	full_screen_button.pressed.connect(_toggle_full_screen)
	if offer == "tip":
		var tip := Label.new()
		tip.name = "InstallTip"
		# (iPhones keep the home screen's saves apart from the browser's.)
		tip.text = "Full screen: tap Share, then Add to Home Screen. It has its own save."
		tip.add_theme_font_size_override("font_size", 10)
		tip.add_theme_constant_override("outline_size", 3)
		tip.add_theme_color_override("font_outline_color", Color.BLACK)
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(tip)
		tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		tip.position.y = 4


func _is_full_screen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


## Browsers only allow this right after a key press or tap, so it must stay in the button's own signal.
func _toggle_full_screen() -> void:
	var want := not _is_full_screen()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if want else DisplayServer.WINDOW_MODE_WINDOWED)
	_asked = want
	if want:
		# Two seconds: a slow computer takes a while to switch.
		get_tree().create_timer(2.0).timeout.connect(_check_full_screen)


## Browsers don't count a controller button as a press, and refuse. Say what does work.
func _check_full_screen() -> void:
	_refused = _asked


## Looked up all the time: Esc leaves full screen without telling us.
func _process(_delta: float) -> void:
	show_full_screen_state(_is_full_screen())


func show_full_screen_state(on: bool) -> void:
	if on:
		_refused = false
		_asked = false
	full_screen_button.text = "Leave full screen" if on else "Use Enter or click" if _refused else "Full screen"


func _continue() -> void:
	_go()


func _on_new_game() -> void:
	if FileAccess.file_exists(GameState.save_path):
		menu.visible = false
		confirm.visible = true
		no_button.grab_focus()  # the safe choice is selected first
	else:
		_new_game()


func _new_game() -> void:
	GameState.reset()
	GameState.save()  # overwrite the old save straight away
	_go()


func _close_confirm() -> void:
	confirm.visible = false
	menu.visible = true
	new_game_button.grab_focus()


func _go() -> void:
	started = true
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(first_level)
