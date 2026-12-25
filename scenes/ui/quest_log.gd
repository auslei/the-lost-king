class_name QuestLog
extends Control
## The quest log page: open quests with their next step, then the finished ones.
## Choosing an open quest makes it the one the map points to (gold, marked "following").
## Built from Godot's Button nodes, so arrow keys / d-pad + Enter / A work, and taps too.
##
## Only a page: whoever shows it opens and closes it, and pauses the game.
## Make a new one each time, so it lists the quests of that moment.

const GOLD := Color(1.0, 0.85, 0.4)

## Quest id -> its Button (open quests only).
var _buttons := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # fill whatever shows it
	theme = Theme.new()
	theme.default_font_size = 8
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(300, 0)
	center.add_child(box)
	_add_label(box, "Quests" if not entries().is_empty() else "No quests yet")
	for id in Quests.active():
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(choose.bind(id))
		box.add_child(b)
		_buttons[id] = b
	if not Quests.finished().is_empty():
		_add_label(box, "Finished")
	for id in Quests.finished():
		_add_label(box, "   " + Quests.find(id).title).modulate = Color(1, 1, 1, 0.55)
	_refresh()
	visibility_changed.connect(_select_followed)
	_select_followed.call_deferred()  # so keys/pad work at once
	for b in _buttons.values():
		Sfx.wire_button.call_deferred(b)  # after that first focus, so opening doesn't tick


## The quest ids on the page, top to bottom: open ones, then finished ones.
func entries() -> Array:
	return Quests.active() + Quests.finished()


## Follow this quest (does nothing for a finished one).
func choose(id: String) -> void:
	Quests.follow(id)
	_refresh()


func _refresh() -> void:
	for id in _buttons:
		var b: Button = _buttons[id]
		var q := Quests.find(id)
		var followed: bool = id == Quests.followed()
		b.text = "%s%s%s\n%s" % [q.title, "" if q.giver == "" else "  (%s)" % q.giver,
				"   < following" if followed else "", Quests.step_text(id)]
		for state in ["font_color", "font_focus_color", "font_hover_color"]:
			if followed:
				b.add_theme_color_override(state, GOLD)
			else:
				b.remove_theme_color_override(state)


func _select_followed() -> void:
	var b: Button = _buttons.get(Quests.followed())
	if b and is_visible_in_tree():
		b.grab_focus()


func _add_label(box: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	box.add_child(l)
	return l
