class_name Health
extends Node
## Hit points. Add this node to anything that can be hurt (player, mobs, bosses, dummies).
## Other nodes listen to its signals instead of checking every frame.

signal changed(current: float, maximum: float)
signal died

@export var max_health := 100.0

var current: float


func _ready() -> void:
	current = max_health


func is_dead() -> bool:
	return current <= 0.0


## Lowers health. Returns the damage actually dealt (0 if already dead).
func take_damage(amount: float) -> float:
	if is_dead() or amount <= 0.0:
		return 0.0
	var dealt := minf(amount, current)
	current -= dealt
	changed.emit(current, max_health)
	if is_dead():
		died.emit()
	return dealt


func heal(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return
	current = minf(current + amount, max_health)
	changed.emit(current, max_health)


func restore_full() -> void:
	current = max_health
	changed.emit(current, max_health)
