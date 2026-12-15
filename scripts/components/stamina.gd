class_name Stamina
extends Node
## Stamina, soulslike rules:
## - An action is allowed while stamina is above 0, even if it costs more than is left
##   (stamina then drops to 0). This lets a tired player still take one last swing.
## - After spending, stamina waits `regen_delay` seconds, then refills at `regen_rate` per second.

signal changed(current: float, maximum: float)
## An action was refused because the bar is empty (the HUD flashes the bar).
signal refused

@export var max_stamina := 100.0
@export var regen_rate := 45.0
@export var regen_delay := 0.6

## Blocking slows refilling (set by the Block state). 1 = normal speed.
var regen_multiplier := 1.0
var current: float
var _delay_left := 0.0


func _ready() -> void:
	current = max_stamina


func _physics_process(delta: float) -> void:
	tick(delta)


## Returns true and spends if any stamina is left; false (and spends nothing) at 0.
func try_spend(amount: float) -> bool:
	if current <= 0.0:
		refused.emit()
		return false
	current = maxf(current - amount, 0.0)
	_delay_left = regen_delay
	changed.emit(current, max_stamina)
	return true


## Refill over time. Public so tests can step it directly.
func tick(delta: float) -> void:
	if _delay_left > 0.0:
		_delay_left -= delta
		return
	if current < max_stamina:
		current = minf(current + regen_rate * regen_multiplier * delta, max_stamina)
		changed.emit(current, max_stamina)
