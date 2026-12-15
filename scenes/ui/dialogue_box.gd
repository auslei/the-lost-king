class_name DialogueBox
extends CanvasLayer
## The talking box at the bottom of the screen: who speaks, and what they say.
## The text types itself out. E / Enter / pad A: finish the line at once, or,
## if it's already shown, go to the next line (`advanced` signal).

signal advanced

## Letters per second for the typing effect.
@export var chars_per_second := 45.0

const SPEAKER_COLORS := {StoryText.KNIGHT: Color(1.0, 0.85, 0.5), StoryText.WANDERER: Color(0.7, 0.85, 1.0)}

var _speaker: Label
var _text: Label
var _shown := 0.0
var _born_frame := 0  # presses on the frame the box appeared started it; ignore them


func _ready() -> void:
	_born_frame = Engine.get_process_frames()
	layer = 9
	var theme := Theme.new()
	theme.default_font_size = 8
	var panel := PanelContainer.new()
	panel.theme = theme
	panel.position = Vector2(40, 60)  # upper screen, so it never hides the characters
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
	hint.text = "Up/Y >"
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
