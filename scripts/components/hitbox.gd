class_name Hitbox
extends Area2D
## The "this hurts" zone of a weapon or attack. Switched on only during the
## striking frames of an attack. Each switch-on hits each target at most once.
##
## Collision layers decide who can be hit: the player's hitbox only "sees"
## enemy hurtboxes and vice versa (set in the scene's Collision settings).
##
## How it works: the area always keeps track of what overlaps it. While switched
## on, every physics frame it hits anything overlapping that it hasn't hit yet.
## On/off is a plain flag, so it takes effect immediately.

signal landed(hurtbox: Hurtbox)

var damage := 0.0
## How far (px) this hit shoves a mob back. Set by the attacker; mobs subtract
## their own knockback_resistance.
var knockback := 0.0
## Hazards (fire, spikes) can't be blocked or parried: there's nothing to deflect.
var unblockable := false
var _active := false
var _already_hit: Array[Hurtbox] = []


func _ready() -> void:
	# Note: don't set monitorable = false here. Godot then stops reporting static
	# bodies (walls, floors) to this area. Nothing scans for hitboxes anyway: they sit on layer 0.
	monitoring = true


func activate(amount: float, push := 0.0) -> void:
	damage = amount
	knockback = push
	_already_hit.clear()
	_active = true


func deactivate() -> void:
	_active = false


func is_active() -> bool:
	return _active


func _physics_process(_delta: float) -> void:
	if not _active:
		return
	for area in get_overlapping_areas():
		if not _active:
			return  # a hit can switch us off (e.g. parried)
		if area is Hurtbox and not area in _already_hit:
			_already_hit.append(area)
			if area.receive_hit(self):
				landed.emit(area)
