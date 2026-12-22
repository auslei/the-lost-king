class_name MusicZone
extends Area2D
## A part of a level with its own music (e.g. a village). Walk in: its `track`
## fades in. Walk out: the level's own music comes back.
## Its position is the TOP-LEFT corner; `size` is how far it reaches right and down.
## Must be a child of the level (it asks the level for the music to return to).

@export var track: AudioStream
@export var size := Vector2(320, 240)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # only the player's body
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size / 2.0
	add_child(shape)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body is Player and track:
		Music.play(self, track)


func _on_body_exited(body: Node) -> void:
	var level := get_parent()
	if body is Player and is_inside_tree() and level.has_method("play_level_music"):
		level.play_level_music()
