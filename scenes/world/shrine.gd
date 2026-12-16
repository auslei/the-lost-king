class_name Shrine
extends Area2D
## A checkpoint. Stand at it and press interact (Up / E, pad Y) to rest:
##   - it becomes your respawn point
##   - the game saves
##   - the level reloads: you're healed, Focus is full, every enemy is back
##   - the shrine menu opens (level up, upgrade weapons)

## Must be different for every shrine in the game; the save file remembers it.
@export var shrine_id := "shrine"

@onready var prompt: Label = $Prompt

var _player: Player


func _ready() -> void:
	prompt.text = TouchControls.prompt(prompt.text)  # "Stick up" on phones
	add_to_group("shrine")
	prompt.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(_delta: float) -> void:
	prompt.visible = _player != null and _can_rest()  # hidden mid-swing, in cutscenes...
	if _player and _can_rest() and Input.is_action_just_pressed("interact"):
		rest()


## Only when standing still-ish and free (not mid-swing, rolling or hurt).
func _can_rest() -> bool:
	return _player.machine.is_in(&"Move") and _player.is_on_floor()


func rest() -> void:
	GameState.shrine_id = shrine_id
	GameState.resting = true
	GameState.save()
	var level := get_tree().current_scene
	if level is Level:
		level.restart()


func _on_body_entered(body: Node) -> void:
	if body is Player:
		_player = body
		prompt.visible = true


func _on_body_exited(body: Node) -> void:
	if body == _player:
		_player = null
		prompt.visible = false
