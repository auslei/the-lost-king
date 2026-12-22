class_name EndScreen
extends CanvasLayer
## The end of the game (for now): the screen fades to black, "To be continued..."
## appears, and any button (or a tap) goes back to the title. The save stays,
## so Continue puts you back at your last shrine.
## The words can be changed: EndScreen.open(level, ["Big title", "smaller line", ...]).

const TITLE := "res://scenes/ui/title_screen.tscn"

## Seconds for the fade to black.
@export var fade_time := 1.5
## Seconds before a button press counts (so a held button doesn't skip the screen).
@export var wait_before_input := 2.0

## What the screen says: the first line is the big title, the rest are small.
var lines: Array = ["To be continued...", "Thank you for playing The Lost King"]

var _ready_for_input := false


## Shows the end screen over `level` and pauses the game behind it.
## `words` = [title, smaller lines...]; leave it empty for the usual words.
static func open(level: Node, words: Array = []) -> EndScreen:
	var screen := EndScreen.new()
	if not words.is_empty():
		screen.lines = words
	level.add_child(screen)
	return screen


func _ready() -> void:
	layer = 50  # above everything, touch controls included
	process_mode = Node.PROCESS_MODE_ALWAYS  # works while the game is paused
	get_tree().paused = true
	GameState.set_flag("game_finished")
	GameState.save()
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.modulate.a = 0.0
	add_child(black)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	black.add_child(box)
	for i in lines.size():
		if i == 0:
			_label(box, lines[i], 24, Color(1.0, 0.85, 0.5))
		else:
			_label(box, lines[i], 8, Color(0.8, 0.8, 0.8))
	var hint := _label(box, "Press any button", 8, Color(0.6, 0.6, 0.6))
	hint.name = "Hint"
	hint.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(black, "modulate:a", 1.0, fade_time)
	t.tween_interval(maxf(wait_before_input - fade_time, 0.0))
	t.tween_callback(func(): _ready_for_input = true)
	t.tween_property(hint, "modulate:a", 1.0, 0.5)


func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


## For tests: the words on the screen.
func texts() -> Array[String]:
	var out: Array[String] = []
	out.assign(lines)
	return out


## True once a button press will be taken. For tests.
func ready_for_input() -> bool:
	return _ready_for_input


func _input(event: InputEvent) -> void:
	if not _ready_for_input or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		back_to_title()


func back_to_title() -> void:
	_ready_for_input = false
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE)
