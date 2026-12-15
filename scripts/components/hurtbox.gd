class_name Hurtbox
extends Area2D
## The "I can be hit here" zone. A Hitbox finds it and calls receive_hit().
## The owner (player, enemy) listens to `hurt` and decides what happens
## (lose health, stagger, block, parry... ).

signal hurt(hitbox: Hitbox)

## While true, hits are ignored (e.g. during a dodge roll's invincible frames).
var invincible := false


func _ready() -> void:
	monitoring = false  # a hurtbox doesn't look for anything; hitboxes look for it
	monitorable = true


## Called by a Hitbox. The Hitbox carries everything about the hit:
## .damage, .global_position (where it came from) and .owner (who swung it).
func receive_hit(hitbox: Hitbox) -> bool:
	if invincible:
		return false
	hurt.emit(hitbox)
	return true
