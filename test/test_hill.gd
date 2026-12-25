extends TestCase
## Acceptance tests for docs/completed/hill-ladders-20261225.md: the hill is climbed by walking,
## ladders and ledges, and none of its slopes is steep.
## (Developers: read-only. Only the Orchestrator changes this file, with the plan.)

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "jump"]
const STEEPEST := 14.1  # degrees

var level: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")
	GameState.set_flag("met_wanderer")


func after_each() -> void:
	_let_go()
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(2)


func _let_go() -> void:
	for action in ACTIONS:
		Input.action_release(action)


func _load(open_summit: bool) -> void:
	if open_summit:
		GameState.set_flag("quest:stolen_wife")
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)
	level.player.hurtbox.invincible = true
	for e in level.get_children():
		if e is Enemy and not e is Boss:
			e.queue_free()
	await step(2)


func _route() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var route := level.get_node_or_null("HillRoute")
	assert_true(route != null, "the level has a HillRoute")
	if route:
		for m: Marker2D in route.get_children():
			spots.append(m.global_position)
	return spots


## Goes to `to` with one key held: along the ground, or up / down a ladder. Never jumps.
func _go(to: Vector2) -> bool:
	var p := level.player
	var climb := absf(to.x - p.global_position.x) <= 8.0 and absf(to.y - p.global_position.y) > 16.0
	var from := p.global_position
	var key := ""
	if climb:
		key = "move_up" if to.y < from.y else "move_down"
	else:
		key = "move_right" if to.x > from.x else "move_left"
	Input.action_press(key)
	var there := false
	for i in 1500:
		await step(1)
		if climb:
			there = absf(p.global_position.y - to.y) <= 6.0 and p.is_on_floor()
		else:
			there = absf(p.global_position.x - to.x) <= 3.0
		if there:
			break
	Input.action_release(key)
	await step(12)
	return there and p.global_position.distance_to(to) <= 24.0 and p.is_on_floor()


func test_no_slope_on_the_hill_is_steep() -> void:
	await _load(true)
	var steep := {}
	for cell in level.ground.get_used_cells():
		if cell.x >= 0 or cell.y > 0:
			continue
		var tile := level.ground.get_cell_tile_data(cell)
		for i in tile.get_collision_polygons_count(0):
			var points := tile.get_collision_polygon_points(0, i)
			for n in points.size():
				var edge := (points[(n + 1) % points.size()] - points[n]).abs()
				if edge.x > 0.01 and rad_to_deg(atan2(edge.y, edge.x)) > STEEPEST:
					steep[level.ground.get_cell_atlas_coords(cell)] = steep.get(level.ground.get_cell_atlas_coords(cell), 0) + 1
	assert_true(steep.is_empty(), "steep tiles on the hill: %s" % steep)


func test_up_to_the_summit_and_back_by_walking_and_ladders() -> void:
	await _load(true)
	var route := _route()
	if route.size() < 2:
		return
	assert_true(route[0].y > -16.0 and route[0].x > -200.0, "it starts at the foot of the hill")
	assert_near(route[-1].y, -1376.0, 2.0, "it ends on the summit")
	level.player.global_position = route[0]
	await step(20)
	var ladders := 0
	for i in range(1, route.size()):
		if absf(route[i].x - route[i - 1].x) <= 8.0:
			ladders += 1
		if not await _go(route[i]):
			assert_true(false, "up: stuck going to stop %d %s, at %s" % [i, route[i], level.player.global_position])
			return
	assert_true(ladders >= 5, "with ladders on the way (%d)" % ladders)
	for i in range(route.size() - 2, -1, -1):
		if not await _go(route[i]):
			assert_true(false, "down: stuck going to stop %d %s, at %s" % [i, route[i], level.player.global_position])
			return


func test_there_are_ledges_to_jump_up() -> void:
	await _load(true)
	var tops := []
	for l in level.get_children():
		if l is Ladder:
			tops.append(l.global_position)
	var ledges := 0
	for p in level.get_children():
		if not p is OneWayPlatform or p.global_position.x >= -16.0 or p.global_position.y >= -16.0:
			continue
		var span := Rect2(p.global_position - Vector2(1, 2), Vector2(p.width_tiles * 16 + 2, 4))
		if not tops.any(func(t: Vector2) -> bool: return span.has_point(t)):
			ledges += 1
	assert_true(ledges >= 4, "ledges on the hill (%d)" % ledges)


func test_the_rockfall_cannot_be_jumped_or_climbed_round() -> void:
	await _load(false)
	var seal := level.get_node_or_null("SummitSeal") as Rockfall
	var path := level.get_node("Markers/SummitPath") as Marker2D
	assert_true(seal != null, "the rockfall is there")
	assert_near(path.global_position.y, -1376.0, 2.0, "the path ends on the summit's level")
	level.player.global_position = path.global_position
	await step(20)
	Input.action_press("move_left")
	for i in 300:
		if i % 40 == 0:
			Input.action_press("jump")
		elif i % 40 == 25:
			Input.action_release("jump")
		await step(1)
	assert_true(level.player.global_position.x > seal.global_position.x + 70.0, "he is still east of it (x %d)" % level.player.global_position.x)


func test_rams_and_hurlers_stand_on_flat_ground() -> void:
	GameState.set_flag("quest:stolen_wife")
	level = load(CEMETERY).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	for e in level.get_children():
		if not (e.name.begins_with("Ram") or e.name.begins_with("Hurler")):
			continue
		var below := ground.local_to_map(e.position)
		var found := false
		for y in range(below.y - 1, below.y + 8):
			var tile := ground.get_cell_tile_data(Vector2i(below.x, y))
			if tile and tile.get_collision_polygons_count(0) > 0:
				found = true
				assert_true(tile.get_collision_polygon_points(0, 0).size() == 4 and ground.get_cell_atlas_coords(Vector2i(below.x, y)).x not in range(14, 28), "%s stands on flat ground" % e.name)
				break
		assert_true(found, "%s has ground under it" % e.name)
	tree.root.add_child(level)
	await step(2)
