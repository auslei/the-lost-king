class_name Level
extends Node2D
## Shared by every level (the Arena and the Cemetery).
## On load it: connects the HUD, puts you at your last shrine, lays out your lost
## Ashes if you died here, and opens the shrine menu if you just rested.
## When you die it drops your Ashes, saves, and reloads the level.
##
## The level's size comes from its Ground tiles: the camera stops at the tile
## edges, invisible walls stand just outside the left and right ends, and falling
## below the lowest tile row (into a pit) kills you. Paint more tiles and all of
## that follows automatically.
##
## Needs children named Player, Hud and Ground (a TileMapLayer). Enemies that
## should die in pits must be direct children of the level.

## Plays when the level loads, unless its once_flag is already set (a Cutscene script).
@export var intro_cutscene: Script
## Background music for this level (loops; keeps playing through reloads). Empty = silence.
@export var music: AudioStream
## Plays while a boss in this level is awake; `music` comes back when it dies. Empty = no change.
@export var boss_music: AudioStream
## This level's own colour filter (a ShaderMaterial using scenes/fx/atmosphere.gdshader).
## Empty = the default cold "Ash" look.
@export var grade: ShaderMaterial
## This level's ground-fog colour. Fully see-through (the default) = the fog's own grey.
@export var fog_color := Color(0, 0, 0, 0)
## Seconds to wait after dying before the level reloads.
@export var restart_delay := 2.0
## How high the camera may go (the sky). Tiles don't decide this, so you can jump
## above the highest platform without the camera stopping.
@export var camera_limit_top := -1000
## How far (pixels) below the bottom of the tiles you fall before a pit kills you.
@export var fall_death_depth := 48.0

@onready var player: Player = $Player
@onready var hud: Hud = $Hud
@onready var ground: TileMapLayer = $Ground

## The level's edges in pixels, worked out from the Ground tiles.
var bounds: Rect2
## The last spot where the player stood on solid ground. If you die in a pit,
## your Ashes are left here instead of at the bottom of the pit.
var _last_safe_position: Vector2
## True from a boss waking until the last awake boss dies (the boss track plays).
var _boss_fight: bool:
	get: return _bosses_awake > 0
## How many bosses are awake and alive (one today; counted so a second boss can't end the music early).
var _bosses_awake := 0


func _ready() -> void:
	bounds = _tile_bounds()
	_set_camera_limits()
	_add_end_walls()
	hud.bind(player)
	var atmosphere := preload("res://scenes/fx/atmosphere.tscn").instantiate()  # the colour filter, under the HUD
	if grade:
		(atmosphere.get_node("Shade") as ColorRect).material = grade
	add_child(atmosphere)
	_add_fog()
	add_child(preload("res://scenes/ui/touch_controls.tscn").instantiate())  # on-screen buttons; only shown on touch screens
	for boss in get_tree().get_nodes_in_group("boss"):
		if is_ancestor_of(boss):
			boss.woke.connect(hud.show_boss.bind(boss))
			if boss_music:
				boss.woke.connect(_set_boss_fight.bind(true))
				boss.died.connect(_set_boss_fight.bind(false))
	player.died.connect(_on_player_died)
	var shrine := _find_shrine(GameState.shrine_id)
	if shrine:
		player.global_position = shrine.global_position
	_last_safe_position = player.global_position
	# Now the knight is where it starts: is that inside a music zone (resting in the village)?
	for zone in get_children():
		if zone is MusicZone:
			zone.inside = zone.contains(player.global_position)
	update_music()
	var pile := GameState.dropped
	if not pile.is_empty() and pile.scene == scene_file_path:
		AshPile.spawn(self, Vector2(pile.x, pile.y))
	if intro_cutscene:
		var intro: Cutscene = intro_cutscene.new()
		if GameState.has_flag(intro.once_flag):
			pass
		elif GameState.resting or GameState.shrine_id != "":
			GameState.set_flag(intro.once_flag)  # a save from before the intro existed: already past the start
		else:
			CutsceneDirector.run(self, intro)
	if GameState.resting:
		GameState.resting = false
		player.focus.gain(player.focus.max_focus)  # resting refills Focus
		GameState.refill_potions()  # ...and your potions
		ShrineMenu.open(self, player)


func _physics_process(_delta: float) -> void:
	var pit_y := bounds.end.y + fall_death_depth
	for e in get_children():  # enemies knocked into a pit die too (a boss would otherwise fall forever)
		if e is Enemy and e.global_position.y > pit_y:
			e.die()
	if player.machine.is_in(&"Dead"):
		return
	if player.is_on_floor():
		_last_safe_position = player.global_position
	elif player.global_position.y > pit_y:
		player.die()


## The rectangle covered by Ground tiles, in pixels.
func _tile_bounds() -> Rect2:
	var cells := ground.get_used_rect()
	var tile := Vector2(ground.tile_set.tile_size)
	return Rect2(ground.position + Vector2(cells.position) * tile, Vector2(cells.size) * tile)


func _set_camera_limits() -> void:
	var camera: Camera2D = player.get_node("Camera")
	camera.limit_left = int(bounds.position.x)
	camera.limit_right = int(bounds.end.x)
	camera.limit_top = camera_limit_top
	camera.limit_bottom = int(bounds.end.y)


## Two tall invisible walls just outside the left and right tile edges.
func _add_end_walls() -> void:
	var walls := StaticBody2D.new()
	walls.name = "EndWalls"
	for x in [bounds.position.x - 16.0, bounds.end.x + 16.0]:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(32, 4000)
		shape.shape = rect
		shape.position = Vector2(x, bounds.end.y - 2000.0)
		walls.add_child(shape)
	add_child(walls)


func _find_shrine(id: String) -> Shrine:
	for s in get_tree().get_nodes_in_group("shrine"):
		if s.shrine_id == id and is_ancestor_of(s):
			return s
	return null


## Reload the level: every enemy comes back. Only when this level is the running
## scene (tests build levels by hand and check the result themselves).
func restart() -> void:
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()


func _on_player_died() -> void:
	var spot := player.global_position
	if not player.is_on_floor():  # died in the air (maybe over a pit): leave the Ashes where you last stood
		spot = _last_safe_position
	GameState.drop_ashes(scene_file_path, spot)
	GameState.refill_potions()  # you wake at the shrine with full potions
	GameState.save()
	await get_tree().create_timer(restart_delay).timeout
	restart()


func _set_boss_fight(on: bool) -> void:
	_bosses_awake = maxi(_bosses_awake + (1 if on else -1), 0)
	update_music()


## Plays the track that fits right now. A boss fight wins, then a MusicZone the
## knight stands in, then the level's own `music` (or silence if it has none).
## Everything that changes the music calls this, so they can't disagree.
func update_music() -> void:
	var track := music
	for zone in get_children():
		if zone is MusicZone and zone.inside and zone.track:
			track = zone.track
	if _boss_fight and boss_music:
		track = boss_music
	if track:
		Music.play(self, track)
	else:
		Music.stop()


## Ground fog. It must cover the scenery (tiles, backgrounds, walls, platforms, shrines...)
## but not the knight, enemies, pickups or effects. So the scenery is pushed back two
## steps in the draw order (z_index), and the fog sits one step back, between the two.
## Anything added later (a fireball, a popup) is at step 0: in front of the fog.
func _add_fog() -> void:
	for child in get_children():
		if _is_scenery(child):
			child.z_index -= 2
			var prompt := child.get_node_or_null("Prompt") as CanvasItem
			if prompt:  # "Up  Rest" and friends stay readable: in front of fog and characters
				prompt.z_as_relative = false
				prompt.z_index = 1
	var fog: Fog = preload("res://scenes/fx/fog.tscn").instantiate()
	fog.z_index = -1
	if fog_color.a > 0.0:
		var mist := fog.get_node("Mist") as ColorRect
		mist.material = mist.material.duplicate()  # our own copy: every fog shares one material otherwise
		(mist.material as ShaderMaterial).set_shader_parameter("fog_color", fog_color)
	ground.add_sibling(fog)


func _is_scenery(node: Node) -> bool:
	return node is TileMapLayer or node.name in [&"Background", &"Decor"] or node is BreakableWall \
			or node is OneWayPlatform or node is Ladder or node is Shrine or node is Treasure \
			or node is HiddenDoor or node is FogGate or node is Chest
