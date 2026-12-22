class_name ShrineMenu
extends CanvasLayer
## The menu shown after resting at a shrine. The game is paused while it's open.
##   Level up       — spend Ashes on one attribute point
##   Upgrade weapon — spend shards (rare shards from +3)
##   Upgrade potions — spend sapphires: red = +1 health potion, blue = +1 mana potion
##   Leave
## Built from Godot's Button nodes, so arrow keys / d-pad + Enter / A already work,
## and so does the mouse. Esc / B goes back.
##
## Open it with ShrineMenu.open(level, player).

const ATTRIBUTE_TEXT := {
	"strength": "Strength      attack damage",
	"endurance": "Endurance     health, stamina",
	"intelligence": "Intelligence  skill damage, Focus",
	"luck": "Luck          ashes, shard drops",
}

var player: Player
var _info: Label
var _message: Label
var _buttons: VBoxContainer
var _back: Callable  # what Esc does on the current page
var _closing := false


static func open(level: Node, p: Player) -> ShrineMenu:
	var menu := ShrineMenu.new()
	menu.player = p
	level.add_child(menu)
	return menu


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps working while the game is paused
	get_tree().paused = true
	_build()
	show_main()


## Saves, hides the menu, and un-pauses once every button is let go, so the press
## that closed the menu (A / Space / click) doesn't also make the knight jump or attack.
func close() -> void:
	GameState.save()
	_closing = true
	visible = false


func _process(_delta: float) -> void:
	if _closing and not Input.is_anything_pressed():
		get_tree().paused = false
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not _closing and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back.call()


# ---------- Pages ----------

func show_main() -> void:
	_page("Rest", close)
	_add("Level up  (%d ashes)" % GameState.level_cost(), show_level_up)
	_add("Upgrade weapon", show_weapons)
	_add("Upgrade potions", show_potions)
	_add("Leave", close)


func show_level_up() -> void:
	_page("Level up: %d ashes for level %d" % [GameState.level_cost(), GameState.level + 1], show_main)
	for a in GameState.ATTRIBUTES:
		var label := "%s   %d" % [ATTRIBUTE_TEXT[a], GameState.attributes[a]]
		_add(label, level_up.bind(a))
	_add("Back", show_main)


func show_weapons() -> void:
	_page("Upgrade weapon", show_main)
	for w in player.arsenal.weapons:
		_add(_weapon_text(w), upgrade.bind(w))
	_add("Back", show_main)


func show_potions() -> void:
	_page("Upgrade potions   Sapphires: %d red, %d blue" % [
			GameState.sapphires["health"], GameState.sapphires["mana"]], show_main)
	for k in GameState.POTIONS:
		_add(_potion_text(k), upgrade_potion.bind(k))
	_add("Back", show_main)


# ---------- Actions (public so tests can call them) ----------

const POTION_NAMES := {"health": "Health potions", "mana": "Mana potions"}
const SAPPHIRE_NAMES := {"health": "red", "mana": "blue"}


func upgrade_potion(kind: String) -> bool:
	var ok := GameState.try_upgrade_potion(kind)
	if ok:
		show_potions()
		_message.text = "%s: %d" % [POTION_NAMES[kind], GameState.potion_max[kind]]
	elif GameState.potion_at_max(kind):
		_message.text = "Already carrying the most"
	else:
		_message.text = "Not enough %s sapphires" % SAPPHIRE_NAMES[kind]
	return ok


func _potion_text(kind: String) -> String:
	var n: int = GameState.potion_max[kind]
	if GameState.potion_at_max(kind):
		return "%s  %d   MAX" % [POTION_NAMES[kind], n]
	var cost: int = GameState.balance.potion_upgrade_cost
	return "%s  %d -> %d   %d %s sapphire%s" % [POTION_NAMES[kind], n, n + 1, cost,
			SAPPHIRE_NAMES[kind], "s" if cost > 1 else ""]


func level_up(attribute: String) -> bool:
	var ok := GameState.try_level_up(attribute)
	if ok:
		player.apply_attributes()
		show_level_up()
		_message.text = "%s raised" % attribute.capitalize()
	else:
		_message.text = "Not enough ashes"
	return ok


func upgrade(weapon: Weapon) -> bool:
	var a := player.arsenal
	var ok := a.try_upgrade(weapon)
	if ok:
		show_weapons()
		_message.text = "%s is now +%d" % [weapon.display_name, a.level_of(weapon)]
	elif a.upgrade_cost(weapon) < 0:
		_message.text = "Already at max level"
	else:
		_message.text = "Not enough %s" % ("rare shards" if a.needs_rare(weapon) else "shards")
	return ok


func _weapon_text(w: Weapon) -> String:
	var a := player.arsenal
	var cost := a.upgrade_cost(w)
	if cost < 0:
		return "%s +%d   MAX" % [w.display_name, a.level_of(w)]
	var what := "rare shard" if a.needs_rare(w) else "shard"
	return "%s +%d -> +%d   %d %s%s" % [w.display_name, a.level_of(w), a.level_of(w) + 1, cost, what, "s" if cost > 1 else ""]


# ---------- Building the UI ----------

func _build() -> void:
	var theme := Theme.new()
	theme.default_font_size = 8
	var dim := ColorRect.new()  # darkens the game behind the menu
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
	_info = Label.new()
	box.add_child(_info)
	_buttons = VBoxContainer.new()
	box.add_child(_buttons)
	_message = Label.new()
	_message.add_theme_color_override("font_color", Color(1.0, 0.8, 0.5))
	box.add_child(_message)


## Clears the buttons and shows a title + your current wallet.
func _page(title: String, back: Callable) -> void:
	_back = back
	for b in _buttons.get_children():
		_buttons.remove_child(b)
		b.queue_free()
	_message.text = ""
	_info.text = "%s\nLevel %d   Ashes %d   Shards %d   Rare %d" % [
		title, GameState.level, GameState.ashes, GameState.shards, GameState.rare_shards]


func _add(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(action)
	_buttons.add_child(b)
	if _buttons.get_child_count() == 1:
		b.grab_focus.call_deferred()  # first button selected, so keys/pad work at once
	Sfx.wire_button.call_deferred(b)  # after that first focus, so a new page doesn't tick
	return b


## For tests: the button texts on the current page.
func button_texts() -> Array[String]:
	var out: Array[String] = []
	for b in _buttons.get_children():
		out.append(b.text)
	return out
