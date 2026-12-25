extends TestCase
## The Cemetery's hill, piece by piece (test_hill.gd walks the whole way): the low ramp tiles,
## the ledges you jump up, the ladders, the map, and the hurlers who watch two of the ladders.

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "jump"]
## The low ramp, 1 px down for every 4 along: the tiles from its high end to its low end.
const RAMP := [Vector2i(24, 4), Vector2i(25, 4), Vector2i(26, 4), Vector2i(27, 4)]
const HILL_LADDERS := ["FoothillLadder", "TerraceLadder", "CliffLadder", "RidgeLadder", "BluffLadder",
		"CaveLadder", "CragLadder", "ShrineLadder", "SummitLadder"]
## Ways up by jumping: where he starts, then every landing up to the top of the cliff.
const LEDGE_WAYS := {
	"foothill": [Vector2(-440, -64), Vector2(-440, -128), Vector2(-496, -192)],
	"terrace": [Vector2(-728, -192), Vector2(-728, -256), Vector2(-784, -320)],
	"cliff": [Vector2(-1048, -320), Vector2(-1048, -384), Vector2(-984, -448), Vector2(-1048, -512), Vector2(-1104, -576)],
	"ridge": [Vector2(-1368, -576), Vector2(-1368, -640), Vector2(-1408, -688), Vector2(-1456, -736)],
	"crag": [Vector2(-2200, -896), Vector2(-2200, -960), Vector2(-2256, -1024)],
}

var level: Level


func after_each() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(2)


## Loads the Cemetery without its monsters, except the ones named in `keep`.
func _load(keep: Array = []) -> void:
	GameState.set_flag("intro_seen")
	GameState.set_flag("met_wanderer")
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)
	for e in level.get_children():
		if e is Enemy and not e is Boss and not String(e.name) in keep:
			e.queue_free()
	await step(2)


func _stand(at: Vector2) -> void:
	level.player.global_position = at
	level.player.velocity = Vector2.ZERO
	await step(15)


# ---------- The ramp tiles ----------

func test_the_ramp_tiles_are_solid_under_one_straight_line() -> void:
	var atlas: TileSetAtlasSource = load("res://scenes/levels/cemetery_tileset.tres").get_source(0)
	for i in RAMP.size():
		var cell: Vector2i = RAMP[i]
		assert_true(atlas.has_tile(cell), "%s exists" % cell)
		var tile := atlas.get_tile_data(cell, 0)
		assert_true(tile.get_collision_polygons_count(0) == 1, "%s is solid" % cell)
		var shape := tile.get_collision_polygon_points(0, 0)
		for x in [-7.0, 0.0, 7.0]:
			var surface: float = -8.0 + 4.0 * i + (x + 8.0) / 4.0
			assert_true(not Geometry2D.is_point_in_polygon(Vector2(x, surface - 0.5), shape), "%s: air just above the line at %d" % [cell, x])
			if surface + 0.5 < 8.0:
				assert_true(Geometry2D.is_point_in_polygon(Vector2(x, surface + 0.5), shape), "%s: ground just below it at %d" % [cell, x])
		var above := cell + Vector2i(0, -1)
		var below := cell + Vector2i(0, 1)
		assert_true(atlas.has_tile(above) and atlas.get_tile_data(above, 0).get_collision_polygons_count(0) == 0, "%s: only grass blades above" % cell)
		assert_true(atlas.has_tile(below) and atlas.get_tile_data(below, 0).get_collision_polygons_count(0) == 1, "%s: solid rock below" % cell)


## Moves `who` until it passes `x`, calling `push` each step. Returns the steps spent in the air, or -1.
func _cross(who: CharacterBody2D, x: float, push: Callable) -> int:
	var way := signf(x - who.global_position.x)
	var airborne := 0
	for i in 600:
		push.call(way)
		await step(1)
		if not who.is_on_floor():
			airborne += 1
		if (who.global_position.x - x) * way >= 0.0:
			return airborne
	return -1


func test_the_knight_walks_every_ramp_both_ways_without_hopping() -> void:
	await _load()
	for ends in [[Vector2(-136, 0), Vector2(-440, -64)], [Vector2(-2330, -1024), Vector2(-2490, -1056)]]:
		await _stand(ends[0])
		for trip in [["move_left", ends[1]], ["move_right", ends[0]]]:
			Input.action_press(trip[0])
			var airborne := await _cross(level.player, trip[1].x, func(_way): pass)
			Input.action_release(trip[0])
			await step(10)
			assert_true(airborne >= 0 and airborne <= 2, "%s to %s on the ground (%d steps in the air)" % [trip[0], trip[1], airborne])
			assert_near(level.player.global_position.y, trip[1].y, 1.0, "%s: at the right height" % trip[0])


func test_a_ram_runs_a_ramp_both_ways_without_hopping() -> void:
	await _load(["Ram4"])
	var ram: Enemy = level.get_node("Ram4")
	ram.set_physics_process(false)  # the test moves it, as its charge does
	ram.global_position = Vector2(-2330, -1024)
	var run := func(way: float) -> void:
		ram.velocity.x = way * ram.chase_speed
		ram.keep_off_ledges()
		ram.apply_gravity(1.0 / 60.0)
		ram.move_and_slide()
	run.call(-1.0)
	await step(1)
	for to in [Vector2(-2490, -1056), Vector2(-2310, -1024)]:
		var airborne: int = await _cross(ram, to.x, run)
		assert_true(airborne >= 0 and airborne <= 2, "to %s on the ground (%d steps in the air)" % [to, airborne])
		assert_near(ram.global_position.y, to.y, 1.0, "at the right height")


# ---------- Ledges ----------

## One held jump, steering to `to`. True if he lands there.
func _jump_to(to: Vector2) -> bool:
	var p := level.player
	Input.action_press("jump")
	for i in 90:
		var off := to.x - p.global_position.x
		Input.action_release("move_left")
		Input.action_release("move_right")
		if absf(off) > 4.0:
			Input.action_press("move_right" if off > 0.0 else "move_left")
		await step(1)
		if i == 30:
			Input.action_release("jump")
		if i > 30 and p.is_on_floor():
			break
	for action in ACTIONS:
		Input.action_release(action)
	await step(10)
	return p.is_on_floor() and absf(p.global_position.y - to.y) <= 2.0


func test_the_ledges_are_climbed_by_jumping() -> void:
	await _load()
	var used := {}
	for way in LEDGE_WAYS:
		var stops: Array = LEDGE_WAYS[way]
		await _stand(stops[0])
		for i in range(1, stops.size()):
			if not await _jump_to(stops[i]):
				assert_true(false, "%s: jump %d misses %s (at %s)" % [way, i, stops[i], level.player.global_position])
				break
			used[stops[i].y] = true
	for piece in level.get_children():
		if piece.name.begins_with("HillLedge"):
			assert_true(used.has(piece.global_position.y), "%s is part of a way up" % piece.name)


# ---------- Ladders ----------

func test_every_hill_ladder_works_up_and_down() -> void:
	await _load()
	var p := level.player
	for ladder_name in HILL_LADDERS:
		var ladder: Ladder = level.get_node(ladder_name)
		await _stand(Vector2(ladder.global_position.x, ladder.bottom()))
		assert_true(p.is_on_floor(), "%s: there is a floor at its foot" % ladder_name)
		for trip in [["move_up", ladder.global_position.y], ["move_down", ladder.bottom()]]:
			Input.action_press(trip[0])
			for i in 400:
				await step(1)
				if i > 5 and p.machine.is_in(&"Move"):
					break
			Input.action_release(trip[0])
			await step(10)
			assert_true(p.is_on_floor(), "%s: %s ends on a floor" % [ladder_name, trip[0]])
			assert_near(p.global_position.y, trip[1], 2.0, "%s: %s gets him there" % [ladder_name, trip[0]])


## The hurlers can reach three ladders, but there is always a way out: going up, just keep
## climbing (the rock goes where you were); going down, let go when he throws.
func test_a_knight_on_a_ladder_can_dodge_the_hurlers() -> void:
	for pair in [["Hurler2", "BluffLadder"], ["HurlerPeak", "CragLadder"], ["HurlerPeak", "ShrineLadder"]]:
		await _load([pair[0]])
		var p := level.player
		var ladder: Ladder = level.get_node(pair[1])
		var threw := 0
		for trip in [["move_up", ladder.bottom(), ladder.global_position.y], ["move_down", ladder.global_position.y, ladder.bottom()]]:
			for rock in _rocks():
				rock.free()
			await _stand(Vector2(ladder.global_position.x, trip[1]))
			p.health.restore_full()
			var old := _rocks()
			Input.action_press(trip[0])
			for i in 400:
				await step(1)
				if _rocks().any(func(r): return not r in old):
					threw += 1
					old = _rocks()
					if trip[0] == "move_down" and p.machine.is_in(&"Climb"):
						Input.action_release("move_down")
						Input.action_press("move_right")
						Input.action_press("jump")
				if i > 5 and p.machine.is_in(&"Move") and p.is_on_floor():
					break
			for action in ACTIONS:
				Input.action_release(action)
			assert_near(p.health.current, p.health.max_health, 0.01, "%s, %s: unhurt (%s)" % [pair[0], pair[1], trip[0]])
			if trip[0] == "move_up":
				assert_near(p.global_position.y, trip[2], 2.0, "%s, %s: he got to the top" % pair)
			else:  # at the foot, or on a ledge on the way
				assert_true(p.global_position.y > trip[1] + 60.0, "%s, %s: he got well down (y %d)" % [pair[0], pair[1], p.global_position.y])
		assert_true(threw > 0, "%s did throw at him on %s" % pair)
		level.free()


## On a ladder he can't attack, roll or block, so a ram must not wait for him at the top.
func test_rams_leave_a_knight_on_a_ladder_alone() -> void:
	for trip in [["Ram1", "FoothillLadder", 0.0], ["Ram2", "CliffLadder", 0.0], ["Ram3", "BluffLadder", -80.0], ["Ram3", "BluffLadder", 80.0], ["Ram3", "CaveLadder", 80.0]]:
		var who := "%s from %d, %s" % [trip[0], trip[2], trip[1]]
		await _load([trip[0]])
		var p := level.player
		var ram: Enemy = level.get_node(trip[0])
		var ladder: Ladder = level.get_node(trip[1])
		ram.global_position.x += trip[2]
		await _stand(Vector2(ladder.global_position.x, ladder.bottom()))
		p.health.restore_full()
		Input.action_press("move_up")
		for i in 900:
			await step(1)
			if i > 5 and p.machine.is_in(&"Move") and p.is_on_floor():
				break
		Input.action_release("move_up")
		assert_near(p.global_position.y, ladder.global_position.y, 2.0, "%s: he gets to the top" % who)
		assert_near(p.health.current, p.health.max_health, 0.01, "%s: unhurt" % who)
		level.free()


func test_a_charging_ram_stops_short_of_a_ladder_top() -> void:
	await _load(["Ram1"])
	var ram: Enemy = level.get_node("Ram1")
	var ladder: Ladder = level.get_node("FoothillLadder")
	await _stand(ladder.global_position)
	level.player.hurtbox.invincible = true
	var charged := false
	var furthest := -INF
	for i in 240:
		await step(1)
		charged = charged or ram.hitbox.is_active()
		furthest = maxf(furthest, ram.global_position.x)
	assert_true(charged, "it does charge at a knight standing at the top")
	assert_true(furthest < ladder.global_position.x - 16.0, "but stops on the ground before it (x %d)" % furthest)


func test_grabbing_a_ladder_saves_him_from_a_ram_that_is_already_coming() -> void:
	# [ram, ladder, the knight starts at its top?, wait for the charge itself (or only its wind-up)]
	for case in [["Ram1", "FoothillLadder", true, true], ["Ram1", "FoothillLadder", true, false], ["Ram4", "ShrineLadder", false, false], ["Ram4", "ShrineLadder", false, true]]:
		var who := "%s, %s, %s" % [case[0], case[1], "charging" if case[3] else "winding up"]
		await _load([case[0]])
		var p := level.player
		var ram: Enemy = level.get_node(case[0])
		var ladder: Ladder = level.get_node(case[1])
		p.global_position = Vector2(ladder.global_position.x, ladder.global_position.y if case[2] else ladder.bottom())
		p.velocity = Vector2.ZERO
		var coming := false
		for i in 300:
			await step(1)
			if ram.hitbox.is_active() if case[3] else ram.machine.is_in(&"Chase"):
				coming = true
				break
		assert_true(coming, "%s: it comes for him" % who)
		p.health.restore_full()
		var key := "move_down" if case[2] else "move_up"
		Input.action_press(key)
		await step(12)
		Input.action_release(key)  # and there he hangs, low or high on the ladder
		assert_true(p.machine.is_in(&"Climb"), "%s: he is on the ladder" % who)
		await step(150)
		assert_near(p.health.current, p.health.max_health, 0.01, "%s: unhurt" % who)
		assert_true(p.machine.is_in(&"Climb"), "%s: still on the ladder" % who)
		level.free()
		Input.action_release(key)


# ---------- Old saves ----------

func test_ashes_lost_on_the_old_slopes_are_not_buried() -> void:
	for spot: Vector2 in [Vector2(-2300, -930), Vector2(-1500, -640)]:  # both inside rock now
		GameState.dropped = {"amount": 50, "scene": CEMETERY, "x": spot.x, "y": spot.y}
		await _load()
		var pile: AshPile = level.get_children().filter(func(c): return c is AshPile)[0]
		assert_true(pile.global_position.y < spot.y - 60.0, "lifted out of the rock (y %d)" % pile.global_position.y)
		await _stand(pile.global_position)
		assert_true(GameState.dropped.is_empty(), "and he can pick it up")
		level.free()


func test_ashes_lost_above_the_new_ground_come_down_to_it() -> void:
	for pair in [[Vector2(-1720, -855), -736.0], [Vector2(-730, -300), -256.0]]:  # over a flat; over a ledge
		GameState.dropped = {"amount": 50, "scene": CEMETERY, "x": pair[0].x, "y": pair[0].y}
		await _load()
		var pile: AshPile = level.get_children().filter(func(c): return c is AshPile)[0]
		await step(5)
		assert_near(pile.global_position.y, pair[1], 1.0, "it lies on the floor below %s" % pair[0])
		level.free()


func test_ashes_on_open_ground_stay_where_they_fell() -> void:
	for spot: Vector2 in [Vector2(600, 0), Vector2(-290, -32), Vector2(-1300, -320)]:  # street, ramp, cave
		GameState.dropped = {"amount": 50, "scene": CEMETERY, "x": spot.x, "y": spot.y}
		await _load()
		var pile: AshPile = level.get_children().filter(func(c): return c is AshPile)[0]
		await step(5)
		assert_true(pile.global_position == spot, "still at %s (%s)" % [spot, pile.global_position])
		level.free()


func _rocks() -> Array:
	return level.get_children().filter(func(c): return c is Rock)


# ---------- The map ----------

func test_the_map_draws_a_low_ramp() -> void:
	await _load()
	var map := MapScreen.open(level)
	var picture := map._bake_ground()
	# The foothill ramp runs from (-416, -64) down to (-160, 0).
	for x in range(-408, -160, 16):
		var surface := -64.0 + (x + 416.0) / 4.0
		var above := picture.get_pixelv(Vector2i(map._to_picture(Vector2(x, surface - 10.0))))
		var below := picture.get_pixelv(Vector2i(map._to_picture(Vector2(x, surface + 10.0))))
		assert_true(above == Color.BLACK, "air above the ramp at x %d" % x)
		assert_true(below == MapScreen.ROCK, "rock below it at x %d" % x)
	tree.paused = false
	map.free()
