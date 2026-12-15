class_name StateMachine
extends Node
## Holds State nodes as children and runs exactly one of them at a time.
## Switch with `change_to("Attack")` — the name is the child node's name.

signal state_changed(state_name: StringName)

@export var initial_state: State

var current: State


func _ready() -> void:
	for child in get_children():
		if child is State:
			child.actor = owner
			child.machine = self
	# Wait until the owner (e.g. Player) has finished _ready before entering the first state.
	await owner.ready
	current = initial_state
	current.enter()


func physics_update(delta: float) -> void:
	if current:
		current.physics_update(delta)


func change_to(state_name: StringName, msg := {}) -> void:
	var next: State = get_node_or_null(NodePath(state_name))
	assert(next != null, "No state called " + state_name)
	current.exit()
	current = next
	current.enter(msg)
	state_changed.emit(state_name)


func is_in(state_name: StringName) -> bool:
	return current != null and current.name == state_name
