class_name ConfirmMenu
extends CanvasLayer
## A small yes / no question in the middle of the screen. The game is paused while it's open.
## "No" comes first and is selected, so a stray press never says yes. Esc / B also means no.
## Built from Godot's Button nodes, so arrow keys / d-pad + Enter / A work, and taps too.
##
## Open it with ConfirmMenu.open(level, "Question?", "Yes", "No") and listen to `chosen`.

## The answer: true = yes.
signal chosen(yes: bool)

var question := ""
var yes_text := "Yes"
var no_text := "No"
## Set this (in a `chosen` listener) when the answer opened something that pauses the game
## itself, like the end screen: this menu then leaves the pause alone when it closes.
var keep_paused := false
var _buttons: VBoxContainer
var _closing := false


static func open(level: Node, ask: String, yes := "Yes", no := "No") -> ConfirmMenu:
	var menu := ConfirmMenu.new()
	menu.question = ask
	menu.yes_text = yes
	menu.no_text = no
	level.add_child(menu)
	return menu


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps working while the game is paused
	get_tree().paused = true
	var theme := Theme.new()
	theme.default_font_size = 8
	var dim := ColorRect.new()  # darkens the game behind the question
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.theme = theme
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(200, 0)
	panel.add_child(box)
	var label := Label.new()
	label.text = question
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	_buttons = VBoxContainer.new()
	box.add_child(_buttons)
	_add(no_text, false)
	_add(yes_text, true)


func _add(text: String, answer: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(choose.bind(answer))
	_buttons.add_child(b)
	if _buttons.get_child_count() == 1:
		b.grab_focus.call_deferred()  # first button ("no") selected, so keys/pad work at once
	Sfx.wire_button.call_deferred(b)  # after that first focus, so opening doesn't tick
	return b


## Answers the question and closes. The game un-pauses once every button is let go, so the
## press that answered doesn't also make the knight jump or attack.
func choose(yes: bool) -> void:
	if _closing:
		return
	_closing = true
	visible = false
	chosen.emit(yes)


func _process(_delta: float) -> void:
	if _closing and not Input.is_anything_pressed():
		if not keep_paused:
			get_tree().paused = false
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not _closing and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		choose(false)


## For tests: the button texts, top to bottom.
func button_texts() -> Array[String]:
	var out: Array[String] = []
	for b in _buttons.get_children():
		out.append(b.text)
	return out
