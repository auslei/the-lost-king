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

## Potion row (built in code, under the weapon line): a flask icon + "left/max" per kind.
var potion_icons := {}
var potion_labels := {}
## "Ashes 120   Shards 3 ..." line, under the potions.
var wallet_label: Label
## Big gold line in the middle of the screen: "Greatsword found". Hidden most of the time.
var banner: Label
var _banner_tween: Tween
## How long the banner stays before it fades (s).
@export var banner_time := 2.5


func _ready() -> void:
	boss_box.position.x = (get_viewport().get_visible_rect().size.x - 480) / 2  # centred on wide phones
	var row := HBoxContainer.new()
	row.position = weapon_label.position + Vector2(0, 11)
	row.add_theme_constant_override("separation", 3)
	$Bars.add_child(row)
	for k in GameState.POTIONS:
		var icon := PotionIcon.new(Color(0.9, 0.2, 0.25) if k == "health" else Color(0.3, 0.45, 1.0))
		row.add_child(icon)
		var label: Label = weapon_label.duplicate()
		label.position = Vector2.ZERO
		label.custom_minimum_size.x = 26
		row.add_child(label)
		potion_icons[k] = icon
		potion_labels[k] = label
	wallet_label = weapon_label.duplicate()
	wallet_label.position = weapon_label.position + Vector2(0, 23)
	$Bars.add_child(wallet_label)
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


## "Greatsword +2", then the potions, then "Ashes 120   Shards 3 ..."
func _show_progress(arsenal: Arsenal) -> void:
	var w := arsenal.current()
	weapon_label.text = "%s +%d" % [w.display_name, arsenal.level_of(w)]
	for k in GameState.POTIONS:
		potion_labels[k].text = "%d/%d" % [GameState.potions[k], GameState.potion_max[k]]
		potion_icons[k].set_state(k == GameState.selected_potion, GameState.potions[k] == 0)
	wallet_label.text = "Ashes %d   Shards %d   Rare %d   Sapphires: %d red, %d blue" % [
		GameState.ashes, GameState.shards, GameState.rare_shards,
		GameState.sapphires["health"], GameState.sapphires["mana"]]


func _on_weapon_found(path: String) -> void:
	var w = load(path) if ResourceLoader.exists(path) else null
	if w is Weapon:
		show_banner("%s found" % w.display_name)


## Shows `text` big in the middle of the screen, then fades it out.
func show_banner(text: String) -> void:
	banner.text = text
	banner.modulate.a = 1.0
	banner.show()
	var knight := get_parent().get_node_or_null("Player") as Node2D  # the sound plays where the knight stands
	if knight:
		Sfx.play(knight, Sfx.RISE, 1.6)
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

	func _init(c: Color) -> void:
		color = c
		custom_minimum_size = Vector2(11, 11)

	func set_state(is_selected: bool, is_empty: bool) -> void:
		selected = is_selected
		empty = is_empty
		queue_redraw()

	func _draw() -> void:
		var fill := color.darkened(0.75) if empty else color
		draw_rect(Rect2(4, 0, 3, 2), Color(0.75, 0.6, 0.4))  # cork
		draw_rect(Rect2(4, 2, 3, 3), fill)  # neck
		draw_circle(Vector2(5.5, 7.5), 3.5, fill)  # bulb
		draw_circle(Vector2(4.5, 6.5), 1.0, Color(1, 1, 1, 0.5))  # shine
		if selected:
			draw_arc(Vector2(5.5, 6.0), 5.5, 0.0, TAU, 20, Color(1.0, 0.85, 0.4), 1.0)
