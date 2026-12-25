extends TestCase
## M9: the Cemetery, the first real level. Checks it's wired together correctly —
## so a slip while editing the level in the editor shows up here.

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const ACTIONS := ["move_left", "move_right", "move_up", "jump"]

var level: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")  # these tests aren't about the intro
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	if is_instance_valid(level):
		level.queue_free()
	for c in tree.get_nodes_in_group("cutscene"):
		c.queue_free()
	await step(1)


func test_fresh_game_starts_at_the_left_end() -> void:
	assert_true(level.player.global_position.x < 200.0, "player starts near the gate (x=%.1f)" % level.player.global_position.x)
	assert_true(level.bounds.position.x <= 0.0 and level.bounds.size.x > 3000.0, "a long level; the mountain lies west of x 0 (%s)" % level.bounds)


func test_shrines_have_different_ids_and_the_intro_one_exists() -> void:
	var ids := []
	for s in tree.get_nodes_in_group("shrine"):
		if level.is_ancestor_of(s):
			assert_true(not s.shrine_id in ids, "shrine id '%s' used once" % s.shrine_id)
			ids.append(s.shrine_id)
	assert_true(ids.size() >= 2, "at least two shrines (%d)" % ids.size())
	assert_true(level.get_node_or_null("Shrine") is Shrine, "a node named Shrine for the wake-up intro")


func test_fog_gates_guard_the_two_bosses() -> void:
	# Since the vertical world: the Bell Warden holds the old gate, the Hellcat waits in the deep hall.
	for pair in [["FogGate", "BellWarden"], ["DeepFogGate", "Hellcat"]]:
		var gate: FogGate = level.get_node(pair[0])
		var boss: Boss = level.get_node(pair[1])
		assert_true(gate.boss == boss, "%s is wired to %s" % pair)
		assert_true(absf(gate.global_position.y - boss.global_position.y) < 1.0, "%s and %s are on the same floor" % pair)
	assert_true(level.get_node("FogGate").global_position.x < level.get_node("BellWarden").global_position.x, "the warden is past its gate")


func test_every_walker_starts_on_the_ground() -> void:
	await step(30)
	var walkers := 0
	for e in level.get_children():
		if not e is Enemy or e is Boss or e.flying:
			continue
		walkers += 1
		assert_true(e.is_on_floor(), "%s stands on ground (at %s)" % [e.name, e.global_position])
	assert_true(walkers >= 6, "the level has its skeletons (%d)" % walkers)


func test_old_road_end_trigger_is_gone() -> void:
	assert_true(level.get_node_or_null("RoadOnward") == null, "no 'road continues' stand-in: the village is there now")
	assert_true(level.get_node_or_null("ElderTobin") != null, "the village replaced it")


func test_a_walker_follows_you_down_the_hill_steps() -> void:
	var skel: Enemy = level.get_node("Deserter4")  # (a skeleton stood here before the vertical world)
	skel.global_position = Vector2(2175, -64)  # hill top, just past the steps
	level.player.hurtbox.invincible = true
	level.player.global_position = Vector2(2040, -4)  # below, at the foot of the steps (on the crypt dip's lip)
	await step(240)
	assert_true(skel.global_position.y > -2.0, "stepped down the steps to your level (y=%.1f)" % skel.global_position.y)


## Every enemy starts in open air (flyers too), never inside the level's solid tiles.
func test_no_enemy_starts_inside_the_tiles() -> void:
	var count := 0
	for e in level.get_children():
		if not e is Enemy:
			continue
		count += 1
		assert_true(not _in_world(e.global_position + Vector2(0, -8)), "%s is not inside a tile (at %s)" % [e.name, e.global_position])
	assert_true(count >= 15, "old and new mobs are all there (%d)" % count)
	assert_true(_in_world(Vector2(600, 24)), "the check works: a point under the ground is inside")


func _in_world(point: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = point
	q.collision_mask = 1
	return not level.get_world_2d().direct_space_state.intersect_point(q).is_empty()


func test_new_mobs_are_placed() -> void:
	var kinds := {}
	for e in level.get_children():
		if e is Enemy:
			kinds[e.scene_file_path.get_file()] = kinds.get(e.scene_file_path.get_file(), 0) + 1
	for k in ["hell_hound.tscn", "fire_skull.tscn", "hell_beast.tscn", "dark_ghost.tscn"]:
		assert_true(kinds.get(k, 0) >= 2, "at least two %s (%d)" % [k, kinds.get(k, 0)])


func test_secret_ids_are_unique_and_set() -> void:
	var walls := []
	var treasures := []
	for n in level.get_children():
		if n is BreakableWall:
			assert_true(n.wall_id != "" and not n.wall_id in walls, "wall id '%s' set and used once" % n.wall_id)
			walls.append(n.wall_id)
		elif n is Treasure:
			assert_true(n.once_id != "" and not n.once_id in treasures, "treasure id '%s' set and used once" % n.once_id)
			treasures.append(n.once_id)
	assert_true(walls.size() == 3, "three breakable walls (%d)" % walls.size())
	assert_true(treasures.size() == 4, "four hidden treasures (the weapons are in chests now) (%d)" % treasures.size())


func test_every_ladder_top_meets_a_platform() -> void:
	var ladders := 0
	for l in level.get_children():
		if not l is Ladder:
			continue
		ladders += 1
		var met := false
		for p in level.get_children():
			if p is OneWayPlatform and absf(p.global_position.y - l.global_position.y) < 0.5 \
					and l.global_position.x > p.global_position.x and l.global_position.x < p.global_position.x + p.width_tiles * 16:
				met = true
		assert_true(met, "%s's top is on a platform" % l.name)
		var foot := level.ground.local_to_map(Vector2(l.global_position.x, l.bottom() + 8))
		assert_true(level.ground.get_cell_source_id(foot) != -1, "%s's foot is on the ground" % l.name)
	assert_true(ladders == 14, "fourteen ladders: grave field, Weaver house, crypt, well, deep hall, cliff, mountain cave, seven on the hill (%d)" % ladders)


# ---------- Secrets: each treasure sits behind its wall ----------

## [wall, treasure node names, where the player stands on the open side]
const SECRETS := [
	["WallGraveAlcove", ["TreasureGraveAlcove"], Vector2(1230, -112)],
	["WallHillCrypt", ["TreasureHillCrypt"], Vector2(2070, 32)],
	["WallVillageAttic", ["TreasureAtticRed", "TreasureAtticBlue"], Vector2(5450, -144)],
]


func _walk_right(frames: int) -> void:
	Input.action_press("move_right")
	await step(frames)
	Input.action_release("move_right")
	await step(2)


func _ray_hits(from: Vector2, to: Vector2) -> Object:
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	return level.get_world_2d().direct_space_state.intersect_ray(q).get("collider")


func test_each_treasure_is_behind_its_wall_until_it_breaks() -> void:
	level.player.hurtbox.invincible = true
	await step(40)  # treasures drop their pickups to the floor
	for s in SECRETS:
		var wall: BreakableWall = level.get_node(s[0])
		var eye: Vector2 = s[2] + Vector2(0, -20)
		for t in s[1]:
			var pickup: Pickup = level.get_node(t).pickup
			assert_true(is_instance_valid(pickup), "%s lies on its floor" % t)
			assert_true(_ray_hits(eye, pickup.global_position + Vector2(0, -4)) == wall, "%s: the wall is in the way" % t)
		level.player.global_position = s[2]
		await step(3)
		await _walk_right(60)
		assert_true(level.player.global_position.x < wall.global_position.x, "%s stops you (x %.1f)" % [s[0], level.player.global_position.x])
		for t in s[1]:
			assert_true(not GameState.has_flag("treasure:" + level.get_node(t).once_id), "%s not reachable yet" % t)
		for i in wall.hits_to_break:
			var hit := make_hit(level.player, 10.0, wall.global_position)
			hit.owner = level.player
			wall.get_node("Hurtbox").receive_hit(hit)
		await step(2)
		assert_true(not is_instance_valid(wall), "%s breaks" % s[0])
		var ids := []
		for t in s[1]:
			ids.append(level.get_node(t).once_id)
		await _walk_right(90)
		for id in ids:
			assert_true(GameState.has_flag("treasure:" + id), "%s collected once the wall is down" % id)
