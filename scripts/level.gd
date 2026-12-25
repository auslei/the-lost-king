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
## Seconds the colour filter and fog take to change when you walk into or out of a LookZone.
@export var look_fade_time := 1.0
## Seconds to wait after dying before the level reloads.
@export var restart_delay := 2.0
## How high the camera may go (the sky) in a flat level, so you can jump above the
## highest platform without the camera stopping. A level with a mountain goes higher
## by itself: the camera always reaches SKY_ABOVE_TILES above the highest tile.
@export var camera_limit_top := -1000
## How far above the knight's feet the middle of the screen sits (px). High, so you see more
## sky than rock: on the ground strip the view is framed as it was before the map grew downwards.
@export var camera_lift := 87.0
## How far (pixels) below the bottom of the tiles you fall before a pit kills you.
@export var fall_death_depth := 48.0

## The "Ash" filter's settings: used for any setting a `grade` does not spell out.
const ASH_LOOK := {
	"desaturate": 0.62,
	"shadow_tint": Color(0.75, 0.88, 1.0),
	"light_tint": Color(1.0, 0.97, 0.86),
	"gain": 1.25,
	"contrast": 1.1,
	"vignette": 0.25,
}
## The map remembers where you have been in squares of this many pixels (3 x 3 tiles).
const EXPLORE_CELL := 48
## What counts as "been there", measured from the knight's feet (px): about what the screen
## shows, but only the floor itself below him, so walking over a cave doesn't give it away.
const EXPLORE_REACH := Rect2(-240, -192, 480, 224)
## Pixels of sky the camera can show above the highest ground tile.
const SKY_ABOVE_TILES := 400
## A newly explored place is written to the save file at most this many seconds later.
const EXPLORE_SAVE_TIME := 10.0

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
## The cells marked as seen last (see _explore).
var _explored_area: Rect2i
## Seconds since you reached a new place that isn't in the save file yet (-1 = nothing to save).
var _unsaved_time := -1.0
## The colour filter on screen. This level's own copy: fades write into it, never
## into a `grade` (those are shared between levels and reloads).
var _shade: ShaderMaterial
## The fade between two looks that is running now (null = none).
var _look_tween: Tween


func _ready() -> void:
	bounds = _tile_bounds()
	_set_camera_limits()
	_add_end_walls()
	hud.bind(player)
	var atmosphere := preload("res://scenes/fx/atmosphere.tscn").instantiate()  # the colour filter, under the HUD
	var shade := atmosphere.get_node("Shade") as ColorRect
	_shade = shade.material.duplicate()
	shade.material = _shade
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
	# Now the knight is where it starts: is that inside a music or look zone (resting in the village)?
	for zone in get_children():
		if zone is MusicZone or zone is LookZone:
			zone.inside = zone.contains(player.global_position)
	update_music()
	update_look(true)  # no fade: the level opens already looking right
	var pile := GameState.dropped
	if not pile.is_empty() and pile.scene == scene_file_path:
		AshPile.spawn(self, _out_of_the_rock(Vector2(pile.x, pile.y)))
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


func _physics_process(delta: float) -> void:
	var pit_y := bounds.end.y + fall_death_depth
	for e in get_children():  # enemies knocked into a pit die too (a boss would otherwise fall forever)
		if e is Enemy and e.global_position.y > pit_y:
			e.die()
	if player.machine.is_in(&"Dead"):
		return
	_explore()
	if _unsaved_time >= 0.0:
		_unsaved_time += delta
		if _unsaved_time >= EXPLORE_SAVE_TIME:
			_save_explored()
	if player.is_on_floor():
		_last_safe_position = player.global_position
	elif player.global_position.y > pit_y:
		player.die()


## The map button. (Not heard while the game is paused: Godot skips paused nodes.)
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("open_map") and MapScreen.can_open(self):
		MapScreen.open(self)
		get_viewport().set_input_as_handled()


## Closing the window or switching away saves, so places explored since the last save stay
## on the map. (Browsers don't tell us about either: there, _save_explored's timer does it.)
func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] \
			and is_inside_tree():
		_save_explored()


## Not during the intro: it sets your shrine before it ends, and a save with a shrine but no
## finished intro counts as "past the start", so the intro would never play again.
func _save_explored() -> void:
	var scene := get_tree().get_first_node_in_group("cutscene") as CutsceneDirector
	if scene and intro_cutscene and scene.cutscene.get_script() == intro_cutscene:
		return
	_unsaved_time = -1.0
	GameState.save()


## Which explore cell a world position lies in.
static func cell_of(world_position: Vector2) -> Vector2i:
	return Vector2i((world_position / EXPLORE_CELL).floor())


## Marks the cells around the knight as seen, for the map. Only when he reaches new ones,
## and only in memory: the next save writes them to the file (after EXPLORE_SAVE_TIME at the latest).
func _explore() -> void:
	var first := cell_of(player.global_position + EXPLORE_REACH.position)
	var last := cell_of(player.global_position + EXPLORE_REACH.end)
	var area := Rect2i(first, last - first + Vector2i.ONE)
	if area == _explored_area:
		return
	_explored_area = area
	var seen: Dictionary = GameState.explored.get_or_add(scene_file_path, {})
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			if not seen.has(Vector2i(x, y)):
				seen[Vector2i(x, y)] = true
				_unsaved_time = maxf(_unsaved_time, 0.0)


## The rectangle covered by Ground tiles, in pixels.
func _tile_bounds() -> Rect2:
	var cells := ground.get_used_rect()
	var tile := Vector2(ground.tile_set.tile_size)
	return Rect2(ground.position + Vector2(cells.position) * tile, Vector2(cells.size) * tile)


func _set_camera_limits() -> void:
	var camera: Camera2D = player.get_node("Camera")
	camera.limit_left = int(bounds.position.x)
	camera.limit_right = int(bounds.end.x)
	camera.limit_top = mini(camera_limit_top, int(bounds.position.y) - SKY_ABOVE_TILES)  # a mountain is never cut off
	camera.limit_bottom = int(bounds.end.y)
	camera.position.y = -camera_lift


## Two tall invisible walls just outside the left and right tile edges. They reach
## from above the highest point the camera shows down to where a fall kills.
## (Call after _set_camera_limits.)
func _add_end_walls() -> void:
	var top := (player.get_node("Camera") as Camera2D).limit_top - 200.0
	var bottom := bounds.end.y + fall_death_depth
	var walls := StaticBody2D.new()
	walls.name = "EndWalls"
	for x in [bounds.position.x - 16.0, bounds.end.x + 16.0]:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(32, bottom - top)
		shape.shape = rect
		shape.position = Vector2(x, (top + bottom) / 2.0)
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


## Shows the look that fits right now: the LookZone the knight stands in (the last
## one in the scene tree if several overlap), else the level's own `grade` with fog.
## The colour filter and the fog fade there over `look_fade_time` seconds;
## `at_once` skips the fade (used when the level loads).
## Everything that changes the look calls this, so they can't disagree.
func update_look(at_once := false) -> void:
	var look := grade
	var fog_alpha := 1.0
	for zone in get_children():
		if zone is LookZone and zone.inside:
			look = zone.grade
			fog_alpha = 1.0 if zone.fog else 0.0
	if _look_tween:
		_look_tween.kill()  # a new fade starts from wherever the old one got to
	var fog := get_node("Fog") as Node2D
	var targets := {}  # setting name -> the value to end on
	for setting in ASH_LOOK:
		var value: Variant = look.get_shader_parameter(setting) if look else null
		targets[setting] = ASH_LOOK[setting] if value == null else value
	if at_once or look_fade_time <= 0.0:
		for setting in targets:
			_shade.set_shader_parameter(setting, targets[setting])
		fog.modulate.a = fog_alpha
		return
	_look_tween = create_tween().set_parallel()
	for setting in targets:
		_look_tween.tween_property(_shade, "shader_parameter/" + setting, targets[setting], look_fade_time)
	_look_tween.tween_property(fog, "modulate:a", fog_alpha, look_fade_time)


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
			or node is HiddenDoor or node is FogGate or node is Chest or node is Portal or node is SecretCover \
			or node is Rockfall or node is GuardGate or node is Barricade


## An older save can hold a spot that is inside rock now, because the ground was changed since.
## Returns the top of the ground above such a spot; any other spot comes back unchanged.
func _out_of_the_rock(spot: Vector2) -> Vector2:
	var cell := ground.local_to_map(ground.to_local(spot))
	if not (_is_rock(cell) and _is_rock(cell + Vector2i.UP)):
		return spot  # in the open, or no deeper than the ground's top tile: he can reach it
	while _is_rock(cell + Vector2i.UP):
		cell += Vector2i.UP
	return Vector2(spot.x, ground.to_global(ground.map_to_local(cell)).y - 8.0)


## Solid or hollow rock. A slope's own tile (row 4 of the sheet) doesn't count: its surface is open.
func _is_rock(cell: Vector2i) -> bool:
	var tile := ground.get_cell_tile_data(cell)
	var kind := ground.get_cell_atlas_coords(cell)
	if tile == null or (kind.y == 4 and kind.x >= 14):
		return false
	return tile.get_collision_polygons_count(0) > 0 or kind == MapScreen.HOLLOW_ROCK
