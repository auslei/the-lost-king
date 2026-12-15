class_name Hitbox
extends Area2D
## The "this hurts" zone of a weapon or attack. Switched on only during the
## striking frames of an attack. Each switch-on hits each target at most once.
##
## Collision layers decide who can be hit: the player's hitbox only "sees"
## enemy hurtboxes and vice versa (set in the scene's Collision settings).

signal landed(hurtbox: Hurtbox)

var damage := 0.0
var _already_hit: Array[Hurtbox] = []


func _ready() -> void:
	monitorable = false
	area_entered.connect(_on_area_entered)
	deactivate()


func activate(amount: float) -> void:
	damage = amount
	_already_hit.clear()
	monitoring = true  # targets already inside also count: Godot reports them as "entered" next physics step


func deactivate() -> void:
	set_deferred("monitoring", false)


func is_active() -> bool:
	return monitoring


func _on_area_entered(area: Area2D) -> void:
	if not monitoring or not area is Hurtbox or area in _already_hit:
		return
	_already_hit.append(area)
	if area.receive_hit(damage, global_position):
		landed.emit(area)
