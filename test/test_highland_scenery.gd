extends TestCase
## Acceptance tests for docs/completed/highland-scenery-20261222.md: the first stage's
## backdrops, ground, props, buildings and villagers are our own "golden highland" art.

const ARENA := "res://scenes/levels/arena.tscn"
const CEMETERY := "res://scenes/levels/cemetery.tscn"
const TITLE := "res://scenes/ui/title_screen.tscn"
const OURS := "res://assets/sprites/highland/"
## Folders of the old art packs that must no longer be on screen.
const OLD := ["/gothicvania-cemetery/environment/", "/gothicvania-town/environment/", "/gothicvania-town/villagers/"]
## Villager scene -> [idle frames, frame width, frame height] (same as the old art).
const VILLAGERS := {
	"res://scenes/npcs/villager_bram.tscn": [5, 40, 47],
	"res://scenes/npcs/villager_elder.tscn": [8, 34, 42],
	"res://scenes/npcs/villager_mara.tscn": [7, 37, 46],
}

## The Cemetery's ground: number of tiles and a fingerprint of where they are.
const GROUND_CELLS := 32001
const GROUND_HASH := 1385531713

var scene: Node


func before_each() -> void:
	GameState.set_flag("intro_seen")


func after_each() -> void:
	if is_instance_valid(scene):
		scene.queue_free()
	clear_audio()
	await step(1)


func _load(path: String) -> void:
	scene = load(path).instantiate()
	tree.root.add_child(scene)
	await step(3)


## Every picture a node shows: its `texture`, its animation frames, its tile set's sheets.
func _pictures(node: Node) -> Array[String]:
	var out: Array[String] = []
	var found: Array[Texture2D] = []
	if "texture" in node and node.texture is Texture2D:
		found.append(node.texture)
	if node is AnimatedSprite2D and node.sprite_frames:
		for anim in node.sprite_frames.get_animation_names():
			for i in node.sprite_frames.get_frame_count(anim):
				found.append(node.sprite_frames.get_frame_texture(anim, i))
	if node is TileMapLayer and node.tile_set:
		for i in node.tile_set.get_source_count():
			var source := node.tile_set.get_source(node.tile_set.get_source_id(i)) as TileSetAtlasSource
			if source:
				found.append(source.texture)
	for t in found:
		while t is AtlasTexture:  # a frame cut out of a sheet: look at the sheet
			t = t.atlas
		if t:
			out.append(t.resource_path)
	return out


func _everything(root: Node) -> Array[Node]:
	return [root] + root.find_children("*", "", true, false)


# ---------- 1. No old scenery left ----------

func test_no_old_pack_scenery_is_on_screen() -> void:
	for path in [CEMETERY, ARENA, TITLE]:
		await _load(path)
		for node in _everything(scene):
			for picture in _pictures(node):
				assert_true(not OLD.any(func(folder): return folder in picture), "%s: %s no longer shows %s" % [path.get_file(), node.name, picture])
		scene.free()


func test_backdrops_ground_shrine_use_highland_art() -> void:
	await _load(CEMETERY)
	var level := scene as Level
	var backdrop: Array[String] = []
	for node in _everything(level.get_node("Background")):
		backdrop.append_array(_pictures(node))
	assert_true(backdrop.size() >= 3, "the backdrop has at least three layers (%d)" % backdrop.size())
	for picture in backdrop + _pictures(level.ground):
		assert_true(picture.begins_with(OURS), "%s is highland art" % picture)
	var shrine_art: Array[String] = []
	for child in level.get_children():
		if child is Shrine or child is OneWayPlatform or child is BreakableWall:
			for node in _everything(child):
				shrine_art.append_array(_pictures(node))
	assert_true(shrine_art.size() > 0, "shrines, platforms and walls have pictures")
	for picture in shrine_art:
		assert_true(picture.begins_with(OURS), "%s is highland art" % picture)


# ---------- 2. Backdrops repeat cleanly ----------

func test_repeating_backdrops_repeat_at_their_picture_width() -> void:
	for path in [CEMETERY, ARENA]:
		await _load(path)
		var layers := scene.get_node("Background").find_children("*", "Parallax2D", true, false)
		assert_true(layers.size() >= 3, "%s has backdrop layers" % path.get_file())
		for layer: Parallax2D in layers:
			if layer.repeat_size.x <= 0.0:
				continue  # a single landmark, not repeated
			var image := layer.get_child(0) as Sprite2D
			assert_true(image != null and image.texture != null, "%s has a picture" % layer.name)
			if image and image.texture:
				assert_near(layer.repeat_size.x, image.texture.get_width() * image.scale.x, 0.01, "%s repeats exactly at its picture's width" % layer.name)
		scene.free()


# ---------- 3. Props stand where they stood ----------

func test_every_prop_stands_on_its_spot() -> void:
	await _load(CEMETERY)
	var props := 0
	for prop in scene.get_node("Decor").get_children():
		if prop is Sprite2D and prop.texture:
			props += 1
			var bottom: float = prop.offset.y + (prop.texture.get_height() / 2.0 if prop.centered else float(prop.texture.get_height()))
			assert_near(bottom * prop.scale.y, 0.0, 1.0, "%s stands on its position" % prop.name)
	assert_true(props >= 30, "the props are still there (%d)" % props)


# ---------- 4. Ground collides where it did ----------

func test_ground_is_where_it_was() -> void:
	# The vertical world (docs/completed/vertical-world-20261223.md) repainted the map around the old
	# strip, so this no longer fingerprints every tile: it checks the old surface at known spots.
	await _load(CEMETERY)
	var ground := (scene as Level).ground
	# The fingerprint of the map as the vertical world left it: any tile added, removed or
	# moved fails here. Changed the map on purpose? Then put the new numbers in.
	var cells: Array = ground.get_used_cells()
	cells.sort()
	assert_true(cells.size() == GROUND_CELLS, "same number of ground tiles (%d)" % cells.size())
	assert_true(hash(cells) == GROUND_HASH, "in the same places (%d)" % hash(cells))
	var walls := 0
	for cell in cells:
		if ground.get_cell_tile_data(cell).get_collision_polygons_count(0) > 0:
			walls += 1
	assert_true(walls == 5313, "same number of solid tiles (%d)" % walls)
	var solid := func(px: Vector2) -> bool:
		var cell := ground.local_to_map(px)
		return ground.get_cell_source_id(cell) != -1 and ground.get_cell_tile_data(cell).get_collision_polygons_count(0) > 0
	for spot in [Vector2(88, 8), Vector2(600, 8), Vector2(2300, -56), Vector2(3470, 8), Vector2(4900, 8), Vector2(5480, -100)]:
		assert_true(solid.call(spot), "solid ground at %s as before" % spot)
	for spot in [Vector2(600, -24), Vector2(1640, 8), Vector2(2536, 8), Vector2(3470, -40), Vector2(2300, -100)]:
		assert_true(not solid.call(spot), "open air at %s as before" % spot)


# ---------- 5. Villagers ----------

func test_villagers_are_redrawn_with_the_old_frame_layout() -> void:
	for path in VILLAGERS:
		var villager: Node = load(path).instantiate()
		var frames: SpriteFrames = villager.find_children("*", "AnimatedSprite2D", true, false)[0].sprite_frames
		var want: Array = VILLAGERS[path]
		assert_true(frames.get_frame_count("idle") == want[0], "%s keeps %d idle frames" % [path.get_file(), want[0]])
		for i in frames.get_frame_count("idle"):
			var t := frames.get_frame_texture("idle", i)
			assert_true(t.get_size() == Vector2(want[1], want[2]), "%s frame %d is %d x %d (%s)" % [path.get_file(), i, want[1], want[2], t.get_size()])
			var sheet: Texture2D = t.atlas if t is AtlasTexture else t
			assert_true(sheet.resource_path.begins_with(OURS), "%s frame %d is our art (%s)" % [path.get_file(), i, sheet.resource_path])
		villager.free()


# ---------- 6. Light ----------

## A shader setting written in the scene (both filter scenes spell their settings out).
func _setting(material: ShaderMaterial, setting: String, fallback: Variant) -> Variant:
	var value: Variant = material.get_shader_parameter(setting)
	assert_true(value != null, "the filter spells out '%s'" % setting)
	return value if value != null else fallback


func _shade(level: Node) -> ShaderMaterial:
	return (level.get_node("Atmosphere/Shade") as ColorRect).material


func test_the_cemetery_has_its_own_warmer_filter() -> void:
	await _load(ARENA)
	var ash := _shade(scene)
	var ash_grey: float = _setting(ash, "desaturate", 1.0)
	var ash_shadow: Color = _setting(ash, "shadow_tint", Color.WHITE)
	assert_near(ash_grey, 0.62, 0.001, "a level with no filter of its own keeps the Ash filter")
	scene.free()
	await _load(CEMETERY)
	var warm := _shade(scene)
	var grey: float = _setting(warm, "desaturate", 1.0)
	var shadow: Color = _setting(warm, "shadow_tint", Color.WHITE)
	assert_true(grey < ash_grey - 0.2, "the Cemetery is less washed-out (%s vs %s)" % [grey, ash_grey])
	assert_true(shadow.r / shadow.b > ash_shadow.r / ash_shadow.b, "and its shadows are warmer")


func test_a_levels_fog_colour_does_not_leak_into_the_next_level() -> void:
	await _load(CEMETERY)
	var gold: Variant = (scene.get_node("Fog/Mist") as ColorRect).material.get_shader_parameter("fog_color")
	assert_true(gold == (scene as Level).fog_color, "the Cemetery's fog has its own colour (%s)" % [gold])
	scene.free()
	await _load(ARENA)
	var grey: Variant = (scene.get_node("Fog/Mist") as ColorRect).material.get_shader_parameter("fog_color")
	assert_true(grey != gold, "the next level's fog is not the Cemetery's colour (%s)" % [grey])


func test_a_hit_wall_flashes() -> void:
	var wall: BreakableWall = load("res://scenes/world/breakable_wall.tscn").instantiate()
	wall.wall_id = "flash_test"
	wall.self_modulate = Color(0.8, 0.8, 0.8)  # a wall tinted to match darker ground
	tree.root.add_child(wall)
	wall._shake = BreakableWall.SHAKE
	assert_true(wall.self_modulate.r > 1.2, "brighter while it shakes")
	wall._shake = 0.0
	assert_true(wall.self_modulate.is_equal_approx(Color(0.8, 0.8, 0.8)), "back to its own tint after")
	wall.free()


func test_the_title_sky_is_not_shown_mirrored() -> void:
	await _load(TITLE)
	var sky := (scene.get_node("Sky") as TextureRect).texture
	assert_true(sky is AtlasTexture and sky.get_width() <= sky.atlas.get_width() / 2, "the title shows one half of the mirrored sky picture")
