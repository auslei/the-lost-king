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


func bind(player: Player) -> void:
	player.health.changed.connect(_set_bar.bind(health_bar))
	player.stamina.changed.connect(_set_bar.bind(stamina_bar))
	player.stamina.refused.connect(_flash_bar.bind(stamina_bar))
	_set_bar(player.health.current, player.health.max_health, health_bar)
	_set_bar(player.stamina.current, player.stamina.max_stamina, stamina_bar)
	player.focus.changed.connect(_set_bar.bind(focus_bar))
	player.focus.refused.connect(_flash_bar.bind(focus_bar))
	_set_bar(player.focus.current, player.focus.max_focus, focus_bar)
	player.arsenal.changed.connect(_show_progress.bind(player.arsenal))
	GameState.changed.connect(_show_progress.bind(player.arsenal))
	_show_progress(player.arsenal)


## "Greatsword +2" and, below it, "Ashes 120   Shards 3   Rare 0"
func _show_progress(arsenal: Arsenal) -> void:
	var w := arsenal.current()
	weapon_label.text = "%s +%d\nAshes %d   Shards %d   Rare %d" % [
		w.display_name, arsenal.level_of(w), GameState.ashes, GameState.shards, GameState.rare_shards]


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


## Quick bright flash: "not enough stamina!"
func _flash_bar(bar: ProgressBar) -> void:
	bar.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(bar, "modulate", Color.WHITE, 0.25)
