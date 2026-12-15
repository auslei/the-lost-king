class_name Focus
extends Node
## Focus: the bar weapon skills spend. Unlike stamina it never refills on its own.
## You earn it by fighting well: landing hits fills a little, a parry fills a lot.

signal changed(current: float, maximum: float)
## A skill was refused: not enough Focus (the HUD flashes the bar).
signal refused

@export var max_focus := 100.0
## Focus at the start. 0 = you have to earn your first skill.
@export var starting_focus := 0.0

var current: float


func _ready() -> void:
	current = starting_focus


func gain(amount: float) -> void:
	current = minf(current + amount, max_focus)
	changed.emit(current, max_focus)


## Spends only if there is enough for the whole cost (no "last gasp" like stamina).
func try_spend(amount: float) -> bool:
	if current < amount:
		refused.emit()
		return false
	current -= amount
	changed.emit(current, max_focus)
	return true
