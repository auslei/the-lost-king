extends Node2D
## The Arena: a test room for trying every mechanic.
## It stops the player's camera at the room's edges so we never see past the walls.

@export var camera_limit_left := -640
@export var camera_limit_right := 640
@export var camera_limit_top := -1000
## Floor surface is y = 0; the camera shows 3 tiles of ground below it.
@export var camera_limit_bottom := 48

@onready var camera: Camera2D = $Player/Camera


func _ready() -> void:
	camera.limit_left = camera_limit_left
	camera.limit_right = camera_limit_right
	camera.limit_top = camera_limit_top
	camera.limit_bottom = camera_limit_bottom
