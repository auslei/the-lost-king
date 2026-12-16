class_name Treasure
extends Node2D
## A reward placed in the level (e.g. in a hidden room) that can be taken only once.
## On load it puts a Pickup (scenes/world/pickup.gd) on the floor below it.
## Collecting it sets the GameState flag "treasure:<once_id>", and it never
## comes back. Not collected yet? It's there again after a reload.

## Unique name, e.g. "crypt_shards". Empty = can't be remembered (comes back every time).
@export var once_id := ""
@export var kind: Pickup.Kind = Pickup.Kind.SHARD
@export var amount := 1

## The pickup on the floor (null once collected).
var pickup: Pickup


func _ready() -> void:
	if once_id == "":
		push_warning("Treasure '%s' has no once_id: it will come back after collecting" % name)
	elif GameState.has_flag(flag()):
		queue_free()
		return
	# Wait one physics step: the floor's collision isn't ready while the level is still loading.
	await get_tree().physics_frame
	pickup = Pickup.spawn(get_parent(), global_position, kind, amount)
	if pickup:
		pickup.collected.connect(_on_collected)
	else:
		_on_collected()  # no floor below: Pickup.spawn paid out at once
		GameState.save()


func flag() -> String:
	return "treasure:" + once_id


func _on_collected() -> void:
	if once_id != "":
		GameState.set_flag(flag())
	queue_free()
