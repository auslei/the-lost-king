class_name Hud
extends CanvasLayer
## On-screen bars. A CanvasLayer draws on top of the game and ignores the camera.
## Call bind(player) once; after that the bars update themselves through signals.

@onready var health_bar: ProgressBar = $Bars/HealthBar
@onready var stamina_bar: ProgressBar = $Bars/StaminaBar


func bind(player: Player) -> void:
	player.health.changed.connect(_set_bar.bind(health_bar))
	player.stamina.changed.connect(_set_bar.bind(stamina_bar))
	player.stamina.refused.connect(_flash_bar.bind(stamina_bar))
	_set_bar(player.health.current, player.health.max_health, health_bar)
	_set_bar(player.stamina.current, player.stamina.max_stamina, stamina_bar)


func _set_bar(current: float, maximum: float, bar: ProgressBar) -> void:
	bar.max_value = maximum
	bar.value = current


## Quick bright flash: "not enough stamina!"
func _flash_bar(bar: ProgressBar) -> void:
	bar.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(bar, "modulate", Color.WHITE, 0.25)
