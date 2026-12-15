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
## Shards you start with in the Arena, for trying upgrades (U key). 15 = one weapon to +5.
@export var debug_starting_shards := 15

@onready var player: Player = $Player
@onready var camera: Camera2D = $Player/Camera
@onready var hud: Hud = $Hud


func _ready() -> void:
	camera.limit_left = camera_limit_left
	camera.limit_right = camera_limit_right
	camera.limit_top = camera_limit_top
	camera.limit_bottom = camera_limit_bottom
	player.arsenal.shards = debug_starting_shards  # before bind, so the HUD shows it
	hud.bind(player)
	player.died.connect(_on_player_died)


## Debug: U upgrades the weapon in hand (M6 moves this to the shrine).
func _physics_process(_delta: float) -> void:
	if OS.is_debug_build() and Input.is_action_just_pressed("debug_upgrade"):
		var a := player.arsenal
		var w := a.current()
		var cost := a.upgrade_cost(w)
		if a.try_upgrade(w):
			PopupText.spawn(player, "%s +%d" % [w.display_name, a.level_of(w)], Color(0.6, 0.8, 1.0), Vector2(-24, -60))
		elif cost < 0:
			PopupText.spawn(player, "MAX LEVEL", Color(0.8, 0.8, 0.8), Vector2(-20, -60))
		else:
			PopupText.spawn(player, "NEED %d SHARDS" % cost, Color(1, 0.4, 0.3), Vector2(-28, -60))


func _on_player_died() -> void:
	await get_tree().create_timer(restart_delay).timeout
	get_tree().reload_current_scene()  # M6 replaces this with "respawn at last shrine"
