class_name Hurtbox
extends Area2D
## The "I can be hit here" zone. A Hitbox finds it and calls receive_hit().
## The owner (player, enemy) listens to `hurt` and decides what happens
## (lose health, stagger, block, parry... ).

signal hurt(damage: float, from_position: Vector2)

## While true, hits are ignored (e.g. during a dodge roll's invincible frames).
var invincible := false


func _ready() -> void:
	monitoring = false  # a hurtbox doesn't look for anything; hitboxes look for it
	monitorable = true


func receive_hit(damage: float, from_position: Vector2) -> bool:
	if invincible:
		return false
	hurt.emit(damage, from_position)
	return true
