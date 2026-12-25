class_name Hud
extends CanvasLayer
## On-screen bars. A CanvasLayer draws on top of the game and ignores the camera.
## Call bind(player) once; after that the bars update themselves through signals.

@onready var health_bar: ProgressBar = $Bars/HealthBar
@onready var stamina_bar: ProgressBar = $Bars/StaminaBar
@onready var focus_bar: ProgressBar = $Bars/FocusBar
@onready var weapon_label: Label = $Bars/WeaponLabel
@onready var boss_box: Control = $BossBox
@onready var boss_name: Label = $BossBox/BossName
@onready var boss_bar: ProgressBar = $BossBox/BossBar

## Potions (bottom-left, next to the weapon slot): a flask icon + "left/max" per kind.
var potion_icons := {}
var potion_labels := {}
## The picture of the weapon in hand, in its slot (bottom-left).
var weapon_icon: TextureRect
## Touch screens only: what you can tap, "weapon" / "health" / "mana" -> its Control.
var _tap_boxes := {}
## Money, top-right: kind ("ashes", "shards", "rare", "red", "blue") -> the Label with the number.
var wallet := {}
## Big gold line in the middle of the screen: "Greatsword found". Hidden most of the time.
var banner: Label
var _banner_tween: Tween
## Quest id -> its state when we last looked, to notice new and finished ones.
var _quest_states := {}
## How long the banner stays before it fades (s).
@export var banner_time := 2.5
## How wide (px) the boss's health bar is.
@export var boss_bar_width := 220.0
## Touch screens only: how far (px) from the right edge the money row ends (clear of the map button).
@export var touch_wallet_inset := 46.0
## Width and height (px) of the health, stamina and focus bars. (Set here, not in hud.tscn:
## _build_bars places the bars and their frames from these.)
@export var bar_sizes: Array[Vector2] = [Vector2(120, 5), Vector2(96, 4), Vector2(72, 3)]
## Colour of the thin frames around bars and slots.
@export var frame_color := Color(0.62, 0.58, 0.48)

const WALLET_KINDS := ["ashes", "shards", "rare", "red", "blue"]


func _ready() -> void:
	_build_bars()
	_build_corner()
	_build_wallet()
	_build_boss_box()
	banner = Label.new()
	banner.add_theme_font_size_override("font_size", 16)
	banner.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	banner.add_theme_color_override("font_outline_color", Color.BLACK)
	banner.add_theme_constant_override("outline_size", 4)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.hide()
	add_child(banner)
	# Full screen width (so the centred text sits mid-screen), a third of the way down.
	# Anchored to both screen edges, so it stays centred when a phone is turned.
	banner.anchor_right = 1.0
	banner.offset_left = 0
	banner.offset_right = 0
	banner.offset_top = 70
	banner.offset_bottom = 94
	GameState.weapon_found.connect(_on_weapon_found)
	for q in Quests.ALL:
		_quest_states[q.id] = Quests.state(q.id)
	# Deferred = at the end of the frame, so changes made together are told together.
	GameState.changed.connect(_announce_quests, CONNECT_DEFERRED)


## Top-left: health, stamina, focus, each in a thin frame with a diamond at its left end.
func _build_bars() -> void:
	var y := 7.0
	var bars: Array[ProgressBar] = [health_bar, stamina_bar, focus_bar]
	for i in bars.size():
		var bar := bars[i]
		bar.custom_minimum_size = Vector2.ZERO
		bar.position = Vector2(12, y)
		var bar_size := bar_sizes[i] if i < bar_sizes.size() else Vector2(96, 4)  # a missing entry gets a plain size
		bar.size = bar_size
		_frame(bar, true)
		y += bar_size.y + 5


## Bottom-left: the weapon slot, with the potions and the weapon's name beside it.
## On a touch screen your left thumb lives there, so the group sits under the bars instead,
## bigger, and with a frame around each potion: these are buttons there (see tap_area).
func _build_corner() -> void:
	var touch := TouchControls.touch_screen()
	var corner := Control.new()
	corner.name = "Corner"
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	if touch:
		corner.position = Vector2(8, 38)
	else:
		corner.anchor_top = 1.0
		corner.anchor_bottom = 1.0
		corner.offset_left = 8
		corner.offset_top = -34
		corner.offset_bottom = -34
	var slot := Control.new()
	slot.name = "WeaponSlot"
	slot.size = Vector2(30, 30) if touch else Vector2(24, 24)
	slot.clip_contents = true
	corner.add_child(slot)
	_frame(slot, false)
	weapon_icon = TextureRect.new()
	weapon_icon.name = "WeaponIcon"
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_icon.size = Vector2(38, 15) if touch else Vector2(30, 12)
	weapon_icon.pivot_offset = weapon_icon.size / 2
	weapon_icon.position = slot.size / 2 - weapon_icon.size / 2
	weapon_icon.rotation = -PI / 4  # point up and to the right, so a long weapon fits the square
	slot.add_child(weapon_icon)
	var row := HBoxContainer.new()
	row.name = "Potions"
	row.position = Vector2(37, -2) if touch else Vector2(30, 0)
	row.add_theme_constant_override("separation", 3)
	corner.add_child(row)
	for k in GameState.POTIONS:
		var icon := PotionIcon.new(Color(0.9, 0.2, 0.25) if k == "health" else Color(0.3, 0.45, 1.0))
		icon.name = "Flask_" + k
		var box: Control = row
		if touch:
			icon.zoom = 2.0
			box = _potion_box(row)
			_tap_boxes[k] = box.get_parent()
		box.add_child(icon)
		var label: Label = weapon_label.duplicate()
		label.name = "Count_" + k
		label.position = Vector2.ZERO
		label.custom_minimum_size.x = 18 if touch else 26
		box.add_child(label)
		potion_icons[k] = icon
		potion_labels[k] = label
	weapon_label.reparent(corner)
	weapon_label.position = Vector2(0, 33) if touch else Vector2(30, 13)
	if touch:
		_tap_boxes["weapon"] = slot


## Touch screens: a framed box in `row` that holds one potion. Returns the row inside it.
func _potion_box(row: Control) -> Control:
	var look := StyleBoxFlat.new()  # like Frame, but one that can hold things
	look.bg_color = Color(0.04, 0.04, 0.06, 0.8)
	look.border_color = frame_color
	look.set_border_width_all(1)
	look.content_margin_left = 4
	look.content_margin_right = 2
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", look)
	panel.custom_minimum_size.y = 34  # as high as the weapon slot with its frame
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(panel)
	var inside := HBoxContainer.new()
	inside.add_theme_constant_override("separation", 3)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(inside)
	return inside


## Where a finger can tap "weapon", "health" or "mana" (screen px). Empty without a touch screen.
func tap_area(what: String) -> Rect2:
	if not _tap_boxes.has(what):
		return Rect2()
	return _tap_boxes[what].get_global_rect().grow(2.0 if what == "weapon" else 0.0)  # with its frame


## "I felt that": a short gold glow over what was tapped.
func show_tap(what: String) -> void:
	var area := tap_area(what)
	var glow := ColorRect.new()
	glow.color = Color(1.0, 0.85, 0.4, 0.6)
	glow.position = area.position
	glow.size = area.size
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var tween := glow.create_tween()
	tween.tween_property(glow, "color:a", 0.0, 0.25)
	tween.tween_callback(glow.queue_free)


## Top-right: one icon + number per kind of money, in a row that grows to the left.
func _build_wallet() -> void:
	var row := HBoxContainer.new()
	row.name = "Wallet"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)
	add_child(row)
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	# On a touch screen the map button sits in the top-right corner: stop to the left of it.
	var edge := -touch_wallet_inset if TouchControls.touch_screen() else -8.0
	row.offset_left = edge
	row.offset_right = edge
	row.offset_top = 6
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	for kind in WALLET_KINDS:
		var icon := WalletIcon.new(kind)
		icon.name = "Icon_" + kind
		row.add_child(icon)
		var label: Label = weapon_label.duplicate()
		label.name = "Amount_" + kind
		label.text = "0"
		label.custom_minimum_size.x = 0
		row.add_child(label)
		wallet[kind] = label
		if kind != WALLET_KINDS[-1]:
			var gap := Control.new()  # space before the next kind
			gap.custom_minimum_size.x = 5
			row.add_child(gap)


## Bottom-middle. Anchored to the middle of the bottom edge, so it stays centred
## on wide phones and when the window changes size.
func _build_boss_box() -> void:
	boss_box.anchor_left = 0.5
	boss_box.anchor_right = 0.5
	boss_box.anchor_top = 1.0
	boss_box.anchor_bottom = 1.0
	boss_box.offset_left = -240
	boss_box.offset_right = 240
	boss_box.offset_top = -270
	boss_box.offset_bottom = 0
	# Narrower than the screen's middle 300 px, so it clears the weapon slot's text on the left.
	boss_bar.custom_minimum_size.x = 0
	boss_bar.position.x = 240 - boss_bar_width / 2
	boss_bar.size.x = boss_bar_width
	boss_name.position.x = boss_bar.position.x
	boss_name.size.x = boss_bar.size.x
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_frame(boss_bar, true)


## Puts a thin frame behind `target` (a bar or a slot), in the same parent.
func _frame(target: Control, diamond: bool) -> void:
	var f := Frame.new(frame_color, diamond)
	f.position = target.position - Vector2(2, 2)
	f.size = target.size + Vector2(4, 4)
	target.add_sibling(f)
	f.get_parent().move_child(f, target.get_index())  # just behind the target


func bind(player: Player) -> void:
	player.health.changed.connect(_set_bar.bind(health_bar))
	player.stamina.changed.connect(_set_bar.bind(stamina_bar))
	player.stamina.refused.connect(_flash_bar.bind(stamina_bar))
	_set_bar(player.health.current, player.health.max_health, health_bar)
	_set_bar(player.stamina.current, player.stamina.max_stamina, stamina_bar)
	player.focus.changed.connect(_set_bar.bind(focus_bar))
	player.focus.refused.connect(_flash_bar.bind(focus_bar))
	_set_bar(player.focus.current, player.focus.max_focus, focus_bar)
	player.potion_refused.connect(func(): _flash(potion_icons[GameState.selected_potion]))
	player.arsenal.changed.connect(_show_progress.bind(player.arsenal))
	GameState.changed.connect(_show_progress.bind(player.arsenal))
	_show_progress(player.arsenal)


## The weapon slot ("Greatsword +2" and its picture), the potions and the money.
func _show_progress(arsenal: Arsenal) -> void:
	var w := arsenal.current()
	weapon_label.text = "%s +%d" % [w.display_name, arsenal.level_of(w)]
	weapon_icon.texture = w.sprite
	for k in GameState.POTIONS:
		potion_labels[k].text = "%d/%d" % [GameState.potions[k], GameState.potion_max[k]]
		potion_icons[k].set_state(k == GameState.selected_potion, GameState.potions[k] == 0)
	var amounts := {"ashes": GameState.ashes, "shards": GameState.shards, "rare": GameState.rare_shards,
		"red": GameState.sapphires["health"], "blue": GameState.sapphires["mana"]}
	for kind in wallet:
		wallet[kind].text = str(amounts[kind])


func _on_weapon_found(path: String) -> void:
	var w = load(path) if ResourceLoader.exists(path) else null
	if w is Weapon:
		show_banner("%s found" % w.display_name)


## Tells about quests that changed since we last looked: finished ones first, then new ones.
func _announce_quests() -> void:
	var done: Array[String] = []
	var fresh: Array[String] = []
	for q in Quests.ALL:
		var now := Quests.state(q.id)
		if now == _quest_states[q.id]:
			continue
		_quest_states[q.id] = now
		if now == "done":
			done.append("Quest done: " + q.title)
		elif now == "active":
			fresh.append("New quest: " + q.title)
	if not (done + fresh).is_empty():
		show_banner("\n".join(done + fresh))


## Shows `text` big in the middle of the screen, then fades it out. If another message is
## still up (a boss's weapon and a finished quest), the new one goes on a line below it.
func show_banner(text: String) -> void:
	var still_up := banner.visible and banner.modulate.a == 1.0
	banner.text = banner.text + "\n" + text if still_up else text
	banner.modulate.a = 1.0
	banner.show()
	Sfx.play_ui(self, Sfx.FOUND)
	if _banner_tween:
		_banner_tween.kill()  # an older banner's fade must not hide this one
	_banner_tween = banner.create_tween()
	var tween := _banner_tween
	tween.tween_interval(banner_time)
	tween.tween_property(banner, "modulate:a", 0.0, 0.6)
	tween.tween_callback(banner.hide)


## Big bar at the bottom while a boss fight is on.
func show_boss(boss: Boss) -> void:
	boss_name.text = boss.display_name
	_set_bar(boss.health.current, boss.health.max_health, boss_bar)
	boss.health.changed.connect(_set_bar.bind(boss_bar))
	boss.died.connect(boss_box.hide)
	boss_box.show()


func _set_bar(current: float, maximum: float, bar: ProgressBar) -> void:
	bar.max_value = maximum
	bar.value = current


## Quick bright flash: "not enough stamina!" / "no potions left!"
func _flash_bar(bar: ProgressBar) -> void:
	_flash(bar)


func _flash(node: CanvasItem) -> void:
	node.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(node, "modulate", Color.WHITE, 0.25)


## A little flask drawn in code. The selected one gets a gold ring; an empty one goes dark.
class PotionIcon extends Control:
	var color: Color
	var selected := false
	var empty := false
	## Drawn this many times bigger (touch screens).
	var zoom := 1.0:
		set(value):
			zoom = value
			custom_minimum_size = Vector2(11, 11) * zoom

	func _init(c: Color) -> void:
		color = c
		custom_minimum_size = Vector2(11, 11)

	func set_state(is_selected: bool, is_empty: bool) -> void:
		selected = is_selected
		empty = is_empty
		queue_redraw()

	func _draw() -> void:
		var fill := color.darkened(0.75) if empty else color
		if zoom != 1.0:  # bigger, and in the middle of a taller row
			draw_set_transform(Vector2(0, (size.y - 11.0 * zoom) / 2.0), 0.0, Vector2(zoom, zoom))
		draw_rect(Rect2(4, 0, 3, 2), Color(0.75, 0.6, 0.4))  # cork
		draw_rect(Rect2(4, 2, 3, 3), fill)  # neck
		draw_circle(Vector2(5.5, 7.5), 3.5, fill)  # bulb
		draw_circle(Vector2(4.5, 6.5), 1.0, Color(1, 1, 1, 0.5))  # shine
		if selected:
			draw_arc(Vector2(5.5, 6.0), 5.5, 0.0, TAU, 20, Color(1.0, 0.85, 0.4), 1.0)


## A thin frame with a dark backing, drawn behind a bar or a slot. Bars get a small diamond on the left end.
class Frame extends Control:
	var color: Color
	var diamond: bool

	func _init(c: Color, with_diamond: bool) -> void:
		color = c
		diamond = with_diamond
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.04, 0.06, 0.8))
		for edge in [Rect2(0, 0, size.x, 1), Rect2(0, size.y - 1, size.x, 1), Rect2(0, 0, 1, size.y), Rect2(size.x - 1, 0, 1, size.y)]:
			draw_rect(edge, color)
		if diamond:
			var mid := Vector2(-1, size.y / 2)
			var r := size.y / 2 + 1
			draw_colored_polygon([mid + Vector2(-r, 0), mid + Vector2(0, -r), mid + Vector2(r, 0), mid + Vector2(0, r)], color)
			draw_colored_polygon([mid + Vector2(-r + 2, 0), mid + Vector2(0, -r + 2), mid + Vector2(r - 2, 0), mid + Vector2(0, r - 2)], Color(0.1, 0.1, 0.13))


## A tiny picture for one kind of money: a pale flame for ashes, a diamond for shards
## (gold for rare ones), a round gem for sapphires.
class WalletIcon extends Control:
	var kind: String

	func _init(k: String) -> void:
		kind = k
		custom_minimum_size = Vector2(9, 11)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := Vector2(4.5, 6.0)
		match kind:
			"ashes":
				draw_colored_polygon([mid + Vector2(0, -5), mid + Vector2(3, 0), mid + Vector2(2, 3), mid + Vector2(-2, 3), mid + Vector2(-3, 0)], Color(0.8, 0.82, 0.85))
				draw_colored_polygon([mid + Vector2(0, -2), mid + Vector2(1.5, 1), mid + Vector2(0, 3), mid + Vector2(-1.5, 1)], Color(0.45, 0.48, 0.55))
			"shards", "rare":
				var c := Color(1.0, 0.8, 0.3) if kind == "rare" else Color(0.6, 0.85, 0.95)
				draw_colored_polygon([mid + Vector2(0, -4.5), mid + Vector2(3, 0), mid + Vector2(0, 4.5), mid + Vector2(-3, 0)], c)
				draw_colored_polygon([mid + Vector2(0, -4.5), mid + Vector2(3, 0), mid + Vector2(0, 0)], c.lightened(0.5))
			_:
				var c := Color(0.9, 0.2, 0.25) if kind == "red" else Color(0.3, 0.45, 1.0)
				draw_circle(mid, 3.5, c)
				draw_circle(mid + Vector2(-1, -1), 1.0, Color(1, 1, 1, 0.6))
