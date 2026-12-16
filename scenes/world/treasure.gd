class_name Treasure
extends Node2D
## A reward placed in the level (e.g. in a hidden room) that can be taken only once.
## On load it puts a Pickup (scenes/world/pickup.gd) on the floor below it.
## Collecting it sets the GameState flag "treasure:<once_id>", and it never
## comes back. Not collected yet? It's there again after a reload.

## Unique name, e.g. "crypt_shards". Required: without it the treasure is not placed.
@export var once_id := ""
@export var kind: Pickup.Kind = Pickup.Kind.SHARD
@export var amount := 1

## The pickup on the floor (null once collected).
var pickup: Pickup


func _ready() -> void:
	if once_id == "":
		# Without an id it can't be remembered, so it would pay out again on every load.
		push_error("Treasure '%s' has no once_id: not placed" % name)
		queue_free()
		return
	if GameState.has_flag(flag()):
		queue_free()
		return
	# Wait one physics step: the floor's collision isn't ready while the level is still loading.
	await get_tree().physics_frame
	if not is_inside_tree():
		return  # removed while we waited (e.g. the level was unloaded)
	pickup = Pickup.spawn(get_parent(), global_position, kind, amount)
	if pickup:
		pickup.collected.connect(_on_collected)
	else:
		_on_collected()  # no floor below: Pickup.spawn paid out at once
		GameState.save()


func flag() -> String:
	return "treasure:" + once_id


func _on_collected() -> void:
	GameState.set_flag(flag())
	queue_free()
