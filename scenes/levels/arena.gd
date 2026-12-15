extends Level
## The Arena: a test room for trying every mechanic.
## Respawn, Ashes, shrines and dying come from Level (scripts/level.gd).
## This adds the camera edges and a debug key.

@export var camera_limit_left := -640
@export var camera_limit_right := 1088
@export var camera_limit_top := -1000
## Floor surface is y = 0; the camera shows 3 tiles of ground below it.
@export var camera_limit_bottom := 48

@onready var camera: Camera2D = $Player/Camera


func _ready() -> void:
	super()  # run Level's _ready first
	camera.limit_left = camera_limit_left
	camera.limit_right = camera_limit_right
	camera.limit_top = camera_limit_top
	camera.limit_bottom = camera_limit_bottom


## Debug (editor/test builds only): U gives 100 Ashes, 1 shard and 1 rare shard,
## so you can try levelling and upgrades without farming elites.
func _physics_process(_delta: float) -> void:
	if OS.is_debug_build() and Input.is_action_just_pressed("debug_upgrade"):
		GameState.ashes += 100
		GameState.shards += 1
		GameState.rare_shards += 1
		GameState.changed.emit()
		GameState.save()
		PopupText.spawn(player, "DEBUG +100 ashes +1 shard +1 rare", Color(0.6, 0.8, 1.0), Vector2(-60, -60))
