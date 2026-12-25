class_name DialogueBox
extends CanvasLayer
## The talking box at the bottom of the screen: who speaks, and what they say.
## The text types itself out. E / Enter / pad A / a tap: finish the line at once, or,
## if it's already shown, go to the next line (`advanced` signal).

signal advanced

## Letters per second for the typing effect.
@export var chars_per_second := 45.0

const SPEAKER_COLORS := {StoryText.KNIGHT: Color(1.0, 0.85, 0.5), StoryText.WANDERER: Color(0.7, 0.85, 1.0),
		StoryText.ELDER: Color(0.85, 0.8, 0.7), StoryText.MARA: Color(1.0, 0.7, 0.75), StoryText.BRAM: Color(0.75, 0.9, 0.7), StoryText.GARRICK: Color(0.8, 0.75, 0.95),
		StoryText.CORIN: Color(0.8, 0.85, 0.6), StoryText.ELSBETH: Color(0.6, 0.85, 0.85)}

var _speaker: Label
var _text: Label
var _shown := 0.0
var _born_frame := 0  # presses on the frame the box appeared started it; ignore them
var _tap_frame := -1  # the frame of the last tap: two fingers at once count once


func _ready() -> void:
	_born_frame = Engine.get_process_frames()
	layer = 9
	var theme := Theme.new()
	theme.default_font_size = 8
	var panel := PanelContainer.new()
	panel.theme = theme
	# Upper screen, so it never hides the characters; centred (wide phones are wider than 480).
	panel.position = Vector2((get_viewport().get_visible_rect().size.x - 400) / 2, 60)
	panel.custom_minimum_size = Vector2(400, 56)
	add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_speaker = Label.new()
	box.add_child(_speaker)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(390, 0)
	box.add_child(_text)
	var hint := Label.new()
	hint.text = "Tap >" if TouchControls.touch_screen() else "Up/Y >"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(1, 1, 1, 0.5)
	box.add_child(hint)


func show_line(speaker: String, text: String) -> void:
	_speaker.text = speaker
	_speaker.add_theme_color_override("font_color", SPEAKER_COLORS.get(speaker, Color.WHITE))
	_text.text = text
	_shown = 0.0
	_text.visible_characters = 0


func is_typing() -> bool:
	return _text.visible_characters < _text.text.length()


## What a press does: finish typing, or move on.
func press() -> void:
	if is_typing():
		_text.visible_characters = _text.text.length()
	else:
		advanced.emit()


func line_text() -> String:
	return _text.text


func _process(delta: float) -> void:
	if is_typing():
		_shown += chars_per_second * delta
		_text.visible_characters = mini(int(_shown), _text.text.length())
	if Engine.get_process_frames() == _born_frame:
		return
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		press()


## On a phone, a tap anywhere on the screen counts as a press.
func _input(event: InputEvent) -> void:
	var frame := Engine.get_process_frames()
	if event is InputEventScreenTouch and event.pressed and frame != _born_frame and frame != _tap_frame:
		_tap_frame = frame
		press()
