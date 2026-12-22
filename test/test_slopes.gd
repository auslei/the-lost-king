extends TestCase
## Slope tiles (cemetery_tileset.tres) and moving on them: the knight and a skeleton.
## The room is a hill built twice, mirrored around x = 0, so the right half uses the
## `/` tiles and the left half the `\` tiles. Going right from the middle (1 tile = 16 px):
##   x    0..160   flat floor, top at y = 0
##   x  160..224   45-degree ramp up to y = -64
##   x  224..320   flat shelf at y = -64
##   x  320..448   gentle ramp (1 up per 2 across) up to y = -128
##   x  448..544   flat top at y = -128, then a real ledge: nothing at all beyond x = 544
## Like the real map, the hill is hollow: under its skin the rock has no collision.

const ACTIONS := ["move_left", "move_right", "jump", "dodge", "attack_light"]
const SOURCE := 0
const GRASS := Vector2i(5, 4)
const BODY := Vector2i(5, 5)
const INNER := Vector2i(8, 5)
const WALL := Vector2i(9, 5)
## [`/` tile, its mirror image `\`]
const STEEP := [Vector2i(14, 4), Vector2i(15, 4)]
const GENTLE_LOW := [Vector2i(16, 4), Vector2i(19, 4)]
const GENTLE_HIGH := [Vector2i(17, 4), Vector2i(18, 4)]
const SHELF_Y := -64.0
const TOP_Y := -128.0
const EDGE_X := 544.0

var world: Node2D
var ground: TileMapLayer
var player: Player


func before_each() -> void:
	world = Node2D.new()
	ground = TileMapLayer.new()
	ground.tile_set = load("res://scenes/levels/cemetery_tileset.tres")
	for side in [0, 1]:  # 0 = the right half, 1 = the mirrored left half
		for col in 10:
			_column(side, col, 0, GRASS)
		for i in 4:
			_column(side, 10 + i, -1 - i, STEEP[side])
		for col in range(14, 20):
			_column(side, col, -4, GRASS)
		for i in 4:
			_column(side, 20 + 2 * i, -5 - i, GENTLE_LOW[side])
			_column(side, 21 + 2 * i, -5 - i, GENTLE_HIGH[side])
		for col in range(28, 34):
			_column(side, col, -8, GRASS, col == 33)
	world.add_child(ground)
	player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(100, 0)
	world.add_child(player)
	tree.root.add_child(world)
	await step(10)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	world.queue_free()
	await step(1)


## One column of ground: `top` at tile row `row`, one solid rock tile under it, then
## inner rock (no collision) down to row 1. `solid` = solid all the way (a cliff face).
func _column(side: int, col: int, row: int, top: Vector2i, solid := false) -> void:
	var x := col if side == 0 else -1 - col
	ground.set_cell(Vector2i(x, row), SOURCE, top)
	for y in range(row + 1, 2):
		ground.set_cell(Vector2i(x, y), SOURCE, BODY if solid or y == row + 1 else INNER)


## The height of the hill's surface at `x`.
func _surface(x: float) -> float:
	var ax := absf(x)
	if ax <= 160.0:
		return 0.0
	if ax <= 224.0:
		return -(ax - 160.0)
	if ax <= 320.0:
		return SHELF_Y
	if ax <= 448.0:
		return SHELF_Y - (ax - 320.0) / 2.0
	return TOP_Y


## Where a character's feet rest when it stands at `x`. Its collision box is 14 px wide
## and rests on a slope by its uphill bottom corner, so that is the surface 7 px uphill.
func _feet(x: float) -> float:
	return minf(_surface(x - 7.0), _surface(x + 7.0))


func _put(who: Node2D, x: float) -> void:
	who.global_position = Vector2(x, _feet(x))
	who.set("velocity", Vector2.ZERO)
	await step(10)


## Holds `action` until the knight passes `x` (going `toward`: -1 left, +1 right).
## Returns how many frames he spent in the air; -1 if he never got there.
func _walk(action: String, toward: float, x: float) -> int:
	Input.action_press(action)
	var airborne := 0
	var arrived := false
	for i in 400:
		await step(1)
		if not player.is_on_floor():
			airborne += 1
		if (player.global_position.x - x) * toward >= 0.0:
			arrived = true
			break
	Input.action_release(action)
	await step(2)
	return airborne if arrived else -1


## Walks from `from` to `to` and back, on the right half (side = 1) or the left (side = -1).
func _walk_there_and_back(side: float, from: float, to: float, what: String) -> void:
	var out := "move_right" if side > 0.0 else "move_left"
	var back := "move_left" if side > 0.0 else "move_right"
	await _put(player, side * from)
	var airborne := await _walk(out, side, side * to)
	assert_true(airborne >= 0, "%s: walking alone gets him up (stopped at x %d)" % [what, player.global_position.x])
	assert_true(airborne <= 2, "%s: he stayed on the ground going up (%d frames in the air)" % [what, airborne])
	assert_near(player.global_position.y, _feet(side * to), 3.0, "%s: at the top's height" % what)
	airborne = await _walk(back, -side, side * from)
	assert_true(airborne >= 0, "%s: and back down (stopped at x %d)" % [what, player.global_position.x])
	assert_true(airborne <= 2, "%s: without hopping on the way down (%d frames in the air)" % [what, airborne])
	assert_near(player.global_position.y, _feet(side * from), 3.0, "%s: back at the foot's height" % what)


func _skeleton(x: float) -> Enemy:
	var e: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	e.position = Vector2(x, _feet(x))  # before add_child: it patrols around this spot
	world.add_child(e)
	return e


# ---------- The tiles ----------

func test_the_new_cells_are_in_the_tile_set() -> void:
	var atlas: TileSetAtlasSource = ground.tile_set.get_source(SOURCE)
	for cell in STEEP + GENTLE_LOW + GENTLE_HIGH + [WALL]:
		assert_true(atlas.has_tile(cell), "cell %s exists" % cell)
		if atlas.has_tile(cell):
			assert_true(atlas.get_tile_data(cell, 0).get_collision_polygons_count(0) == 1, "cell %s is solid" % cell)
	assert_true(atlas.has_tile(INNER), "the inner rock cell exists")
	if atlas.has_tile(INNER):
		assert_true(atlas.get_tile_data(INNER, 0).get_collision_polygons_count(0) == 0, "inner rock has no collision")
	# The old cells are still there and still solid.
	assert_true(atlas.get_tile_data(BODY, 0).get_collision_polygons_count(0) == 1, "the body cell is still solid")
	assert_true(atlas.get_tile_data(GRASS, 0).get_collision_polygons_count(0) == 1, "the grass cell is still solid")


func test_slope_cells_are_solid_on_the_right_side() -> void:
	# A `/` slope is highest at its right edge, a `\` at its left edge.
	var atlas: TileSetAtlasSource = ground.tile_set.get_source(SOURCE)
	for pair in [STEEP, GENTLE_LOW, GENTLE_HIGH]:
		for side in [0, 1]:
			var points := atlas.get_tile_data(pair[side], 0).get_collision_polygon_points(0, 0)
			var highest := points[0]
			var lowest := points[0]
			for p in points:
				highest = p if p.y < highest.y else highest
				lowest = p if p.y > lowest.y else lowest
			assert_near(lowest.y, 8.0, 0.01, "%s is solid down to the bottom" % pair[side])
			assert_true(highest.x > 0.0 if side == 0 else highest.x < 0.0, "%s is highest on the right side" % pair[side])


# ---------- The knight ----------

func test_walks_up_and_down_a_45_degree_slope_rising_right() -> void:
	await _walk_there_and_back(1.0, 120.0, 260.0, "45 /")


func test_walks_up_and_down_a_45_degree_slope_rising_left() -> void:
	await _walk_there_and_back(-1.0, 120.0, 260.0, "45 \\")


func test_walks_up_and_down_a_gentle_slope_rising_right() -> void:
	await _walk_there_and_back(1.0, 280.0, 480.0, "gentle /")


func test_walks_up_and_down_a_gentle_slope_rising_left() -> void:
	await _walk_there_and_back(-1.0, 280.0, 480.0, "gentle \\")


func test_does_not_slide_when_standing_on_a_slope() -> void:
	for x in [192.0, -192.0, 384.0, -384.0]:  # the middle of each ramp
		await _put(player, x)
		await step(20)
		var at := player.global_position
		await step(60)
		assert_true(player.is_on_floor(), "standing on the slope at x %d" % x)
		assert_near(player.global_position.x, at.x, 0.01, "no sliding sideways at x %d" % x)
		assert_near(player.global_position.y, at.y, 0.01, "no sinking at x %d" % x)
		assert_near(at.y, _feet(x), 1.0, "and he stands on the surface at x %d" % x)
		# 7 px at 45 degrees, 3.5 px on the gentle slope (half his box's width times the steepness).
		assert_near(player.body.position.y, 7.0 * absf(_surface(x + 8.0) - _surface(x)) / 8.0, 0.1,
			"his picture is lowered so the feet touch the slope at x %d" % x)
	await _put(player, 100.0)
	await step(20)
	assert_near(player.body.position.y, 0.0, 0.01, "on flat ground the picture is not moved")


func test_stops_on_a_slope_when_the_key_is_let_go() -> void:
	await _put(player, 120.0)
	await _walk("move_right", 1.0, 190.0)  # lets go half way up
	await step(20)
	var at := player.global_position
	await step(40)
	assert_true(at.x < 224.0, "he stopped on the ramp")
	assert_near(player.global_position.x, at.x, 0.01, "and does not slide back down")


func test_rolling_down_a_slope_stays_on_the_ground() -> void:
	await _put(player, 240.0)  # on the shelf, just above the 45-degree ramp
	Input.action_press("move_left")
	Input.action_press("dodge")
	await step(2)
	Input.action_release("dodge")
	assert_true(player.machine.is_in(&"Roll"), "he rolls")
	var airborne := 0
	for i in 60:
		if not player.machine.is_in(&"Roll"):
			break
		await step(1)
		if not player.is_on_floor():
			airborne += 1
	assert_true(airborne <= 2, "the roll hugs the slope (%d frames in the air)" % airborne)
	assert_true(player.global_position.y > SHELF_Y + 20.0, "and carried him down it (y %d)" % player.global_position.y)


func test_rolling_up_a_slope_works() -> void:
	await _put(player, 150.0)  # on the floor, just below the 45-degree ramp
	Input.action_press("move_right")
	Input.action_press("dodge")
	await step(2)
	Input.action_release("dodge")
	assert_true(player.machine.is_in(&"Roll"), "he rolls")
	var airborne := 0
	for i in 60:
		if not player.machine.is_in(&"Roll"):
			break
		await step(1)
		if not player.is_on_floor():
			airborne += 1
	assert_true(airborne <= 2, "the roll hugs the slope (%d frames in the air)" % airborne)
	assert_true(player.global_position.y < -20.0, "and carried him up it (y %d)" % player.global_position.y)


func test_attacking_on_a_slope_works_and_does_not_move_him() -> void:
	await _put(player, 192.0)
	var at := player.global_position
	Input.action_press("attack_light")
	await step(2)
	Input.action_release("attack_light")
	assert_true(player.machine.is_in(&"Attack"), "he attacks on the slope")
	for i in 120:
		if player.machine.is_in(&"Move"):
			break
		await step(1)
	assert_true(player.machine.is_in(&"Move"), "the attack ends")
	assert_true(player.is_on_floor(), "still standing")
	assert_near(player.global_position.x, at.x, 1.0, "where he was")
	assert_near(player.global_position.y, at.y, 1.0, "at the same height")


func test_jumping_from_a_slope_leaves_the_ground() -> void:
	for x in [192.0, 384.0]:
		await _put(player, x)
		var from_y := player.global_position.y
		Input.action_press("jump")
		await step(12)
		assert_true(not player.is_on_floor(), "in the air after jumping at x %d" % x)
		assert_true(player.global_position.y < from_y - 20.0, "and well above the slope (rose %d px)" % (from_y - player.global_position.y))
		Input.action_release("jump")
		await step(60)
		assert_true(player.is_on_floor(), "and lands on it again")


func test_flat_ground_speed_is_unchanged() -> void:
	await _put(player, 20.0)
	Input.action_press("move_right")
	await step(40)
	assert_near(player.velocity.x, player.run_speed, 0.5, "full run speed on the flat")
	assert_near(player.global_position.y, 0.0, 0.01, "feet on the floor")


# ---------- A walking monster ----------

func test_a_skeleton_patrols_down_and_up_a_45_degree_slope() -> void:
	await _put(player, -500.0)  # far away, so it keeps patrolling
	var e := _skeleton(224.0)  # at the top of the ramp: its walk covers ramp and shelf
	var lowest := e.global_position.y
	var furthest_right := e.global_position.x
	var airborne := 0
	for i in 700:
		await step(1)
		lowest = maxf(lowest, e.global_position.y)
		furthest_right = maxf(furthest_right, e.global_position.x)
		if i > 10 and not e.is_on_floor():
			airborne += 1
	assert_true(lowest > SHELF_Y + 40.0, "it walked down the slope (lowest y %d)" % lowest)
	assert_true(furthest_right > 270.0, "and back up onto the shelf (furthest x %d)" % furthest_right)
	assert_true(airborne <= 2, "without hopping (%d frames in the air)" % airborne)


func test_a_skeleton_patrols_a_gentle_slope_rising_left() -> void:
	await _put(player, 500.0)
	var e := _skeleton(-384.0)  # the middle of the gentle ramp
	var lowest := e.global_position.y
	var highest := e.global_position.y
	var airborne := 0
	for i in 700:
		await step(1)
		lowest = maxf(lowest, e.global_position.y)
		highest = minf(highest, e.global_position.y)
		if i > 10 and not e.is_on_floor():
			airborne += 1
	assert_true(lowest > _surface(-384.0) + 20.0, "it walked down (lowest y %d)" % lowest)
	assert_true(highest < _surface(-384.0) - 20.0, "and up (highest y %d)" % highest)
	assert_true(airborne <= 2, "without hopping (%d frames in the air)" % airborne)


func test_a_skeleton_chases_the_knight_down_a_slope() -> void:
	await _put(player, 110.0)  # on the floor below
	var e := _skeleton(230.0)  # on the shelf above, close enough to notice him
	var airborne := 0
	for i in 90:
		await step(1)
		if i > 10 and not e.is_on_floor():
			airborne += 1
	assert_true(e.global_position.y > SHELF_Y + 30.0, "it came down the slope after him (y %d)" % e.global_position.y)
	assert_true(airborne <= 2, "without hopping (%d frames in the air)" % airborne)


func test_a_skeleton_still_stops_at_a_real_ledge() -> void:
	await _put(player, -500.0)
	var e := _skeleton(EDGE_X - 30.0)  # its patrol would carry it past the edge
	var furthest := e.global_position.x
	var turned := false
	for i in 500:
		await step(1)
		furthest = maxf(furthest, e.global_position.x)
		turned = turned or e.global_position.x < EDGE_X - 60.0
	assert_true(furthest > EDGE_X - 20.0, "it walked up to the ledge (x %d)" % furthest)
	assert_true(furthest <= EDGE_X, "but not over it (x %d)" % furthest)
	assert_near(e.global_position.y, TOP_Y, 1.0, "it is still on top")
	assert_true(turned, "and it turned back")


func test_ledge_check_helper_tells_slope_from_ledge() -> void:
	await _put(player, -500.0)
	var e := _skeleton(200.0)  # on the 45-degree ramp
	# Make the hill hollow right under the slope tile ahead of it: uphill, the spot it
	# checks is just inside that slope tile, with nothing solid below.
	for row in range(-3, 2):
		ground.set_cell(Vector2i(13, row), SOURCE, INNER)
	await step(10)
	for direction in [-1.0, 1.0]:
		e.velocity.x = direction * e.patrol_speed
		assert_true(not e.keep_off_ledges(), "a slope is not a ledge (going %d)" % direction)
	e.global_position = Vector2(EDGE_X - 4.0, TOP_Y)
	await step(10)
	e.velocity.x = e.patrol_speed
	assert_true(e.keep_off_ledges(), "the end of the hill is a ledge")
	assert_near(e.velocity.x, 0.0, 0.01, "so it stops")
