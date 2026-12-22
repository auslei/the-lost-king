extends TestCase
## Look per layer (LookZone + Level.update_look) and tall-map support in Level:
## docs/completed/vertical-world-20261223.md, step 1, sections 2 and 3.

const ARENA := "res://scenes/levels/arena.tscn"
const SHADER := "res://scenes/fx/atmosphere.gdshader"
const SETTINGS := ["desaturate", "shadow_tint", "light_tint", "gain", "contrast", "vignette"]
## The default "Ash" look (scenes/fx/atmosphere.tscn).
const ASH := {"desaturate": 0.62, "shadow_tint": Color(0.75, 0.88, 1.0), "light_tint": Color(1.0, 0.97, 0.86),
		"gain": 1.25, "contrast": 1.1, "vignette": 0.25}
## A dark, cold look for a zone and a warm one for a level.
const DARK := {"desaturate": 0.9, "shadow_tint": Color(0.5, 0.6, 1.0), "light_tint": Color(0.8, 0.9, 1.0),
		"gain": 0.8, "contrast": 1.3, "vignette": 0.5}
const WARM := {"desaturate": 0.2, "shadow_tint": Color(1.0, 0.8, 0.7), "light_tint": Color(1.0, 0.9, 0.6),
		"gain": 1.5, "contrast": 1.0, "vignette": 0.1}
## Where the test zone is, a spot inside it and a spot outside it (arena floor is y = 0).
const ZONE_AT := Vector2(300, -250)
const ZONE_SIZE := Vector2(300, 300)
const IN := Vector2(450, -4)
const OUT := Vector2(0, -4)

var level: Level
var other: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")


func after_each() -> void:
	Input.action_release("move_left")
	for l in [level, other]:
		if is_instance_valid(l):
			l.queue_free()
	clear_audio()
	await step(1)


func _material(look: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	for setting in look:
		m.set_shader_parameter(setting, look[setting])
	return m


func _zone(grade: ShaderMaterial, fog := false) -> LookZone:
	var zone := LookZone.new()
	zone.position = ZONE_AT
	zone.size = ZONE_SIZE
	zone.grade = grade
	zone.fog = fog
	return zone


## A fresh Arena that is not in the tree yet (add zones, set exports, then _start).
func _arena() -> Level:
	return load(ARENA).instantiate()


func _start() -> void:
	tree.root.add_child(level)
	await step(3)


func _go(spot: Vector2, frames: int) -> void:
	level.player.global_position = spot
	level.player.velocity = Vector2.ZERO
	await step(frames)


func _shade(l: Level = level) -> ShaderMaterial:
	return (l.get_node("Atmosphere/Shade") as ColorRect).material


func _fog_alpha() -> float:
	return (level.get_node("Fog") as Node2D).modulate.a


func _same(a: Variant, b: Variant) -> bool:
	if a is Color:
		return b is Color and a.is_equal_approx(b)
	return (a is float or a is int) and is_equal_approx(a, b)


## Do the six settings of `material` equal `look`?
func _assert_look(material: ShaderMaterial, look: Dictionary, message: String) -> void:
	for setting in SETTINGS:
		var value: Variant = material.get_shader_parameter(setting)
		assert_true(_same(value, look[setting]), "%s: %s is %s, expected %s" % [message, setting, value, look[setting]])


# ---------- The level's own look ----------

func test_a_level_with_no_zone_shows_its_own_look_and_fog() -> void:
	level = _arena()
	await _start()
	_assert_look(_shade(), ASH, "plain arena = Ash")
	assert_near(_fog_alpha(), 1.0, 0.001, "fog shown")
	assert_true(level.get_node("Fog").visible, "fog node visible")
	level.free()
	level = _arena()
	level.grade = _material(WARM)
	await _start()
	_assert_look(_shade(), WARM, "a level with a grade shows it")
	assert_true(_shade() != level.grade, "on its own copy of the material, not the grade itself")


func test_a_grade_that_leaves_settings_out_gets_ash_for_those() -> void:
	level = _arena()
	level.grade = _material({"desaturate": 0.1})
	await _start()
	var expected := ASH.duplicate()
	expected.desaturate = 0.1
	_assert_look(_shade(), expected, "missing settings fall back to Ash")


# ---------- Walking in and out ----------

func test_walking_into_a_zone_fades_to_its_look_and_back() -> void:
	level = _arena()
	level.grade = _material(WARM)
	level.add_child(_zone(_material(DARK)))
	await _start()
	await _go(OUT, 5)
	_assert_look(_shade(), WARM, "outside the zone: the level's look")
	await _go(IN, 30)
	var grey: float = _shade().get_shader_parameter("desaturate")
	assert_true(grey > WARM.desaturate + 0.05 and grey < DARK.desaturate - 0.05, "halfway through the fade the filter is in between (%s)" % grey)
	var tint: Color = _shade().get_shader_parameter("shadow_tint")
	assert_true(tint.r < WARM.shadow_tint.r - 0.02 and tint.r > DARK.shadow_tint.r + 0.02, "colours too (%s)" % tint)
	assert_true(_fog_alpha() > 0.05 and _fog_alpha() < 0.95, "and the fog is half gone (%s)" % _fog_alpha())
	await step(60)
	_assert_look(_shade(), DARK, "after the fade: the zone's look")
	assert_near(_fog_alpha(), 0.0, 0.001, "no fog in the zone")
	await _go(OUT, 90)
	_assert_look(_shade(), WARM, "walked out: the level's look again")
	assert_near(_fog_alpha(), 1.0, 0.001, "with its fog")


func test_a_zone_with_fog_on_keeps_the_fog() -> void:
	level = _arena()
	level.add_child(_zone(_material(DARK), true))
	await _start()
	await _go(IN, 90)
	_assert_look(_shade(), DARK, "the zone's look")
	assert_near(_fog_alpha(), 1.0, 0.001, "fog still shown")


func test_a_zone_added_later_works_too() -> void:
	level = _arena()
	await _start()
	level.add_child(_zone(_material(DARK)))
	await _go(IN, 90)
	_assert_look(_shade(), DARK, "a zone added after the level loaded")


func test_a_zone_with_no_grade_gives_ash() -> void:
	level = _arena()
	level.grade = _material(WARM)
	level.add_child(_zone(null))
	await _start()
	await _go(IN, 90)
	_assert_look(_shade(), ASH, "empty grade = the Ash defaults, not the level's look")
	assert_near(_fog_alpha(), 0.0, 0.001, "and no fog")


func test_of_two_overlapping_zones_the_later_one_wins() -> void:
	level = _arena()
	level.add_child(_zone(_material(WARM), true))
	var later := _zone(_material(DARK))
	later.position = ZONE_AT + Vector2(100, 0)  # covers IN too
	level.add_child(later)
	await _start()
	await _go(IN, 90)
	_assert_look(_shade(), DARK, "the zone lower in the tree wins")
	assert_near(_fog_alpha(), 0.0, 0.001, "its fog setting too")
	await _go(ZONE_AT + Vector2(50, 246), 90)  # only inside the first zone
	_assert_look(_shade(), WARM, "in the first zone alone: its look")
	assert_near(_fog_alpha(), 1.0, 0.001, "and its fog")


func test_turning_back_mid_fade_starts_from_where_the_fade_got_to() -> void:
	level = _arena()
	level.add_child(_zone(_material(DARK)))
	await _start()
	await _go(OUT, 5)
	await _go(IN, 30)
	var mid: float = _shade().get_shader_parameter("gain")
	assert_true(mid < ASH.gain - 0.05 and mid > DARK.gain + 0.05, "mid-fade (%s)" % mid)
	await _go(OUT, 4)
	var after: float = _shade().get_shader_parameter("gain")
	assert_near(after, mid, 0.08, "no jump when the fade turns round")
	await step(30)
	var later: float = _shade().get_shader_parameter("gain")
	assert_true(later > after and later < ASH.gain - 0.01, "it fades back from there, still under way (%s)" % later)
	await step(60)
	_assert_look(_shade(), ASH, "and ends on the level's look")


func test_no_fade_time_means_an_instant_change() -> void:
	level = _arena()
	level.look_fade_time = 0.0
	level.add_child(_zone(_material(DARK)))
	await _start()
	await _go(IN, 5)
	_assert_look(_shade(), DARK, "changed at once")
	assert_near(_fog_alpha(), 0.0, 0.001, "fog too")


# ---------- At load ----------

func test_loading_inside_a_zone_shows_its_look_at_once() -> void:
	level = _arena()
	level.add_child(_zone(_material(DARK)))
	(level.get_node("Player") as Node2D).position = IN
	tree.root.add_child(level)
	assert_near(level.player.global_position.x, IN.x, 1.0, "the knight starts inside the zone")
	_assert_look(_shade(), DARK, "the zone's look from the first moment")
	assert_near(_fog_alpha(), 0.0, 0.001, "and no fog, with no fade")
	await step(10)
	_assert_look(_shade(), DARK, "and it stays")
	await _go(OUT, 90)
	_assert_look(_shade(), ASH, "walking out still fades to the level's look")


# ---------- Nothing leaks ----------

func test_a_fade_changes_no_shared_material() -> void:
	var level_grade := _material(WARM)
	var zone_grade := _material(DARK)
	var probe: Node = load("res://scenes/fx/atmosphere.tscn").instantiate()
	var shared: ShaderMaterial = (probe.get_node("Shade") as ColorRect).material
	probe.free()
	level = _arena()
	level.grade = level_grade
	level.add_child(_zone(zone_grade))
	await _start()
	await _go(IN, 30)  # mid-fade: load a second level now
	other = _arena()
	tree.root.add_child(other)
	_assert_look(_shade(other), ASH, "a second level loaded mid-fade is plain Ash")
	assert_true(_shade(other) != _shade(), "each level has its own filter material")
	await step(60)
	await _go(OUT, 30)
	_assert_look(level_grade, WARM, "the level's grade is untouched")
	_assert_look(zone_grade, DARK, "the zone's grade is untouched")
	_assert_look(shared, ASH, "the material inside atmosphere.tscn is untouched")
	_assert_look(_shade(other), ASH, "and so is the other level")
	assert_true(_shade() != level_grade and _shade() != zone_grade and _shade() != shared, "the filter fades on its own copy")


func test_a_level_closing_while_inside_a_zone_is_quiet() -> void:
	level = _arena()
	level.add_child(_zone(_material(DARK)))
	await _start()
	await _go(IN, 30)
	level.free()  # the runner fails this test on any script error
	await step(2)
	assert_true(not is_instance_valid(level), "closed mid-fade without trouble")


# ---------- Tall maps ----------

## Paint a short row of ground tiles at `row` (16 px each), copying an existing tile.
func _paint(row: int) -> void:
	var ground: TileMapLayer = level.get_node("Ground")
	var from: Vector2i = ground.get_used_cells()[0]
	for x in 4:
		ground.set_cell(Vector2i(x, row), ground.get_cell_source_id(from), ground.get_cell_atlas_coords(from))


func _assert_walls_cover(top: float, bottom: float) -> void:
	var shapes := level.get_node("EndWalls").get_children()
	assert_true(shapes.size() == 2, "two end walls")
	for shape: CollisionShape2D in shapes:
		var half: float = (shape.shape as RectangleShape2D).size.y / 2.0
		assert_true(shape.global_position.y - half <= top, "wall at x %d starts above y %d (top %d)" % [shape.global_position.x, top, shape.global_position.y - half])
		assert_true(shape.global_position.y + half >= bottom, "and ends below y %d (bottom %d)" % [bottom, shape.global_position.y + half])


func test_a_flat_level_keeps_its_camera_top() -> void:
	level = _arena()
	await _start()
	var camera: Camera2D = level.player.get_node("Camera")
	assert_true(camera.limit_top == -1000, "the plain arena: top from the export (%d)" % camera.limit_top)
	_assert_walls_cover(camera.limit_top, level.bounds.end.y)


func test_a_tall_map_raises_the_camera_and_the_walls() -> void:
	level = _arena()
	_paint(-94)  # a peak at y = -1504
	_paint(62)  # and a deep floor ending at y = 1008: a map over 2500 px tall
	await _start()
	assert_true(level.bounds.position.y <= -1500.0 and level.bounds.size.y >= 2500.0, "the map is tall (%s)" % level.bounds)
	var camera: Camera2D = level.player.get_node("Camera")
	assert_true(camera.limit_top <= -1900, "the camera can look 400 px above the peak (%d)" % camera.limit_top)
	assert_true(camera.limit_bottom == 1008, "and down to the lowest tiles (%d)" % camera.limit_bottom)
	_assert_walls_cover(camera.limit_top, level.bounds.end.y)
	# The wall really stops the knight up at the peak.
	var p := level.player
	p.global_position = Vector2(level.bounds.position.x + 20.0, -1600.0)
	Input.action_press("move_left")
	await step(30)
	Input.action_release("move_left")
	assert_true(p.global_position.x > level.bounds.position.x, "the left wall holds high up (x %.1f)" % p.global_position.x)


func test_a_lower_export_still_wins_on_a_tall_map() -> void:
	level = _arena()
	level.camera_limit_top = -3000
	_paint(-94)
	await _start()
	var camera: Camera2D = level.player.get_node("Camera")
	assert_true(camera.limit_top == -3000, "camera_limit_top below the tiles' own limit is kept (%d)" % camera.limit_top)
	_assert_walls_cover(-3000.0, level.bounds.end.y)


func test_pit_death_is_still_below_the_lowest_tiles() -> void:
	level = _arena()
	_paint(62)
	await _start()
	var p := level.player
	p.global_position = Vector2(600, 500)  # far under the old floor, above the new bottom
	await step(3)
	assert_true(not p.machine.is_in(&"Dead"), "falling past the old floor does not kill")
	p.global_position = Vector2(600, level.bounds.end.y + level.fall_death_depth + 20.0)
	await step(3)
	assert_true(p.machine.is_in(&"Dead"), "below the bottom of the map does")
