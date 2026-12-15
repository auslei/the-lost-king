extends Node2D
## The Arena: a test room for trying every mechanic.
## Sets the camera's edges, connects the HUD, and restarts the room when the player dies.

@export var camera_limit_left := -640
@export var camera_limit_right := 640
@export var camera_limit_top := -1000
## Floor surface is y = 0; the camera shows 3 tiles of ground below it.
@export var camera_limit_bottom := 48
## Seconds to wait after dying before the room restarts.
@export var restart_delay := 2.0

@onready var player: Player = $Player
@onready var camera: Camera2D = $Player/Camera
@onready var hud: Hud = $Hud


func _ready() -> void:
	camera.limit_left = camera_limit_left
	camera.limit_right = camera_limit_right
	camera.limit_top = camera_limit_top
	camera.limit_bottom = camera_limit_bottom
	hud.bind(player)
	player.died.connect(_on_player_died)


func _on_player_died() -> void:
	await get_tree().create_timer(restart_delay).timeout
	get_tree().reload_current_scene()  # M6 replaces this with "respawn at last shrine"
