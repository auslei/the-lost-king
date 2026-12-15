extends TestCase
## M9: the Cemetery, the first real level. Checks it's wired together correctly —
## so a slip while editing the level in the editor shows up here.

const CEMETERY := "res://scenes/levels/cemetery.tscn"

var level: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")  # these tests aren't about the intro
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)


func after_each() -> void:
	if is_instance_valid(level):
		level.queue_free()
	for c in tree.get_nodes_in_group("cutscene"):
		c.queue_free()
	await step(1)


func test_the_game_starts_in_the_cemetery() -> void:
	assert_true(ProjectSettings.get_setting("application/run/main_scene") == CEMETERY, "main scene is the Cemetery")


func test_fresh_game_starts_at_the_left_end() -> void:
	assert_true(level.player.global_position.x < 200.0, "player starts near the gate (x=%.1f)" % level.player.global_position.x)
	assert_true(level.bounds.position.x == 0.0 and level.bounds.size.x > 3000.0, "a long level from x 0 (%s)" % level.bounds)


func test_shrines_have_different_ids_and_the_intro_one_exists() -> void:
	var ids := []
	for s in tree.get_nodes_in_group("shrine"):
		if level.is_ancestor_of(s):
			assert_true(not s.shrine_id in ids, "shrine id '%s' used once" % s.shrine_id)
			ids.append(s.shrine_id)
	assert_true(ids.size() >= 2, "at least two shrines (%d)" % ids.size())
	assert_true(level.get_node_or_null("Shrine") is Shrine, "a node named Shrine for the wake-up intro")


func test_fog_gate_guards_the_hellcat() -> void:
	var gate: FogGate = level.get_node("FogGate")
	var cat: Boss = level.get_node("Hellcat")
	assert_true(gate.boss == cat, "gate is wired to the boss")
	assert_true(gate.global_position.x < cat.global_position.x, "boss is past the gate")


func test_every_walker_starts_on_the_ground() -> void:
	await step(30)
	var walkers := 0
	for e in level.get_children():
		if not e is Enemy or e is Boss or e.flying:
			continue
		walkers += 1
		assert_true(e.is_on_floor(), "%s stands on ground (at %s)" % [e.name, e.global_position])
	assert_true(walkers >= 6, "the level has its skeletons (%d)" % walkers)


func test_road_message_waits_for_the_boss() -> void:
	var road: TriggerZone = level.get_node("RoadOnward")
	level.player.global_position = road.global_position
	await step(10)
	assert_true(not CutsceneDirector.is_playing(tree), "boss alive: road stays quiet")
	GameState.defeated_bosses.append("hellcat")
	await step(10)
	assert_true(CutsceneDirector.is_playing(tree), "boss beaten: the road line plays")


func test_skeleton_follows_you_down_the_hill_steps() -> void:
	var skel: Enemy = level.get_node("Skeleton5")
	skel.global_position = Vector2(2190, -64)  # hill top, just past the steps
	level.player.hurtbox.invincible = true
	level.player.global_position = Vector2(2070, -4)  # below, at the foot of the steps
	await step(240)
	assert_true(skel.global_position.y > -2.0, "stepped down 64 px to your level (y=%.1f)" % skel.global_position.y)
