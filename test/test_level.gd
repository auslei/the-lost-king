extends TestCase
## M9: things every Level works out from its Ground tiles — camera limits,
## invisible end walls, and dying when you fall into a pit.

const ARENA := "res://scenes/levels/arena.tscn"

var level: Level


func after_each() -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	if is_instance_valid(level):
		level.queue_free()
	await step(1)


## Builds the Arena. `hole` lists tile columns to erase first (to make a pit);
## `remove` lists node names to take out first.
func _load(hole: Array = [], remove: Array = []) -> void:
	GameState.set_flag("intro_seen")
	level = load(ARENA).instantiate()
	for n in remove:
		level.get_node(n).free()
	var ground: TileMapLayer = level.get_node("Ground")
	for x in hole:
		for y in range(-8, 3):
			ground.erase_cell(Vector2i(x, y))
	tree.root.add_child(level)
	await step(3)


func test_camera_limits_come_from_the_tiles() -> void:
	await _load()
	var cam: Camera2D = level.player.get_node("Camera")
	# Arena tiles run from column -40 to 68 and down to row 2 (16 px tiles).
	assert_true(cam.limit_left == -640, "left = first tile column (got %d)" % cam.limit_left)
	assert_true(cam.limit_right == 1104, "right = end of last tile column (got %d)" % cam.limit_right)
	assert_true(cam.limit_bottom == 48, "bottom = end of lowest tile row (got %d)" % cam.limit_bottom)
	assert_true(cam.limit_top == level.camera_limit_top, "top from the export")


func test_end_walls_stop_you_at_both_edges() -> void:
	await _load()
	var p := level.player
	p.global_position = Vector2(-620, -4)
	Input.action_press("move_left")
	await step(40)
	Input.action_release("move_left")
	assert_true(p.global_position.x > -640, "left wall holds (x=%.1f)" % p.global_position.x)
	p.global_position = Vector2(1086, -4)
	Input.action_press("move_right")
	await step(40)
	Input.action_release("move_right")
	assert_true(p.global_position.x < 1104, "right wall holds (x=%.1f)" % p.global_position.x)


func test_falling_into_a_pit_kills_and_leaves_ashes_on_safe_ground() -> void:
	await _load(range(-3, 4))  # a 7-tile pit around x = 0
	var p := level.player
	GameState.ashes = 50
	p.global_position = Vector2(-90, -4)  # on the floor, just left of the pit (pit starts at x = -48)
	await step(10)
	assert_true(not p.machine.is_in(&"Dead"), "standing on the floor: alive")
	Input.action_press("move_right")  # walk off the edge
	await step(90)
	Input.action_release("move_right")
	assert_true(p.machine.is_in(&"Dead"), "fell below the tiles: dead")
	assert_true(not GameState.dropped.is_empty(), "Ashes dropped")
	var x: float = GameState.dropped.get("x", 999.0)
	assert_true(x > -95.0 and x < -36.0, "pile left at the pit's edge (x=%.1f)" % x)
	assert_true(GameState.dropped.get("y", 999.0) <= 0.5, "pile is on the floor, not in the pit")


func test_skeleton_chasing_you_stops_at_a_pit_edge() -> void:
	await _load(range(10, 14), ["EliteSkeleton", "Ghost", "BuriedSkeleton"])  # pit from x 160 to 224
	var skel: Enemy = level.get_node("Skeleton")  # starts at x 120
	level.player.global_position = Vector2(250, -4)  # across the pit, in sight
	await step(240)
	assert_true(skel.machine.is_in(&"Chase"), "it saw you and chased")
	assert_true(skel.global_position.x < 160.0, "stopped before the pit (x=%.1f)" % skel.global_position.x)
	assert_true(skel.global_position.y < 1.0, "still on the floor (y=%.1f)" % skel.global_position.y)


func test_killed_mid_air_over_a_pit_leaves_ashes_on_safe_ground() -> void:
	await _load(range(-3, 4))
	var p := level.player
	GameState.ashes = 50
	p.global_position = Vector2(-90, -4)
	await step(10)
	Input.action_press("move_right")
	await step(40)  # off the edge, falling, still above the bottom of the tiles
	Input.action_release("move_right")
	assert_true(not p.is_on_floor() and p.global_position.y < 48.0, "falling inside the pit (y=%.1f)" % p.global_position.y)
	p.hurtbox.receive_hit(make_hit(level, 100000.0, p.global_position + Vector2(10, -20)))
	await step(2)
	var x: float = GameState.dropped.get("x", 999.0)
	assert_true(x > -95.0 and x < -36.0, "pile at the pit's edge (x=%.1f)" % x)
	assert_true(GameState.dropped.get("y", 999.0) <= 0.5, "pile on the floor")


func test_enemy_that_falls_into_a_pit_dies_and_pays_out() -> void:
	await _load(range(10, 14), ["EliteSkeleton", "Ghost", "BuriedSkeleton"])
	var skel: Enemy = level.get_node("Skeleton")
	skel.global_position = Vector2(192, -10)  # over the pit
	await step(60)
	assert_true(not is_instance_valid(skel) or skel.machine.is_in(&"Dead"), "fell below the tiles: dead (or already gone)")
	assert_true(GameState.ashes > 0, "its Ashes still count")


func test_patrolling_skeleton_turns_back_at_a_ledge() -> void:
	await _load(range(10, 14), ["EliteSkeleton", "Ghost", "BuriedSkeleton"])
	var skel: Enemy = level.get_node("Skeleton")
	skel.home_x = 400.0  # home is across the pit: patrol keeps wanting to go right
	await step(90)  # reaches the edge (x ~148)
	var lowest_x := skel.global_position.x
	for i in 150:
		await step(1)
		lowest_x = minf(lowest_x, skel.global_position.x)
	assert_true(lowest_x < 125.0, "walks back away from the edge, not stuck at it (min x=%.1f)" % lowest_x)
	assert_true(skel.global_position.y < 1.0, "still on the floor")
