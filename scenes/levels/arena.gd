extends Level
## The Arena: a test room for trying every mechanic.
## Respawn, Ashes, shrines and dying come from Level (scripts/level.gd).
## Camera edges and level walls come from its Ground tiles (also Level).
## This adds a debug key.

## Debug (editor/test builds only): U gives 100 Ashes, 1 shard and 1 rare shard,
## so you can try levelling and upgrades without farming elites.
func _ready() -> void:
	super()
	# The Arena is for trying things: you carry the greatsword and daggers here too (not saved).
	for file in ["greatsword", "daggers"]:
		player.arsenal.add_weapon(load("res://data/weapons/%s.tres" % file))


func _physics_process(delta: float) -> void:
	super(delta)  # Level checks for falling into a pit
	if OS.is_debug_build() and Input.is_action_just_pressed("debug_upgrade"):
		GameState.ashes += 100
		GameState.shards += 1
		GameState.rare_shards += 1
		GameState.changed.emit()
		GameState.save()
		PopupText.spawn(player, "DEBUG +100 ashes +1 shard +1 rare", Color(0.6, 0.8, 1.0), Vector2(-60, -60))
