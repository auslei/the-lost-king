extends TestCase
## Acceptance tests for steps 2-4 of the vertical world (docs/completed/vertical-world-20261223.md):
## the two ground monsters, the two mountain monsters, the Bell Warden and the Hellcat's new den.
## Owned by the Orchestrator: Developers make these pass and do not edit them.
## The room: a flat floor, top at y = 0 (x -800..800), walls at both ends. The knight stands at x = 0.

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const DESERTER := "res://scenes/enemies/deserter.tscn"
const CROW := "res://scenes/enemies/crow.tscn"
const RAM := "res://scenes/enemies/ram.tscn"
const HURLER := "res://scenes/enemies/hurler.tscn"
const WARDEN := "res://scenes/bosses/bell_warden.tscn"
const OLD_KINDS := ["skeleton", "ghost", "dark_ghost", "fire_skull", "hell_hound", "hell_beast"]

var world: Node2D
var player: Player
var level: Level


func before_each() -> void:
	world = null
	level = null


func after_each() -> void:
	for node in [world, level]:
		if node:
			node.queue_free()
	await step(1)
	clear_audio()


func _room() -> void:
	world = Node2D.new()
	for box in [Rect2(-800, 0, 1600, 32), Rect2(-832, -400, 32, 432), Rect2(800, -400, 32, 432)]:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = box.size
		shape.shape = rect
		shape.position = box.position + box.size / 2.0
		body.add_child(shape)
		world.add_child(body)
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	tree.root.add_child(world)
	await step(5)


func _spawn(path: String, at: Vector2) -> Enemy:
	var e: Enemy = load(path).instantiate()
	e.position = at
	world.add_child(e)
	return e


## Waits until the knight (standing still) has lost health, at most `seconds`. True if he did.
func _knight_gets_hurt(seconds: float) -> bool:
	var before := player.health.current
	for i in int(seconds * 60):
		await step(1)
		if player.health.current < before:
			return true
	return false


func _load_cemetery() -> void:
	GameState.set_flag("intro_seen")
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(4)


## Kind (scene file name) -> how many of them are in the given part of the Cemetery.
func _census(where: Callable) -> Dictionary:
	var found := {}
	for child in level.get_children():
		if child is Enemy and not child is Boss and where.call(child.global_position):
			var kind: String = child.scene_file_path.get_file().get_basename()
			found[kind] = found.get(kind, 0) + 1
	return found


# ---------- Step 2: the ground ----------

func test_the_ground_has_deserters_and_crows_and_no_old_monsters() -> void:
	await _load_cemetery()
	var ground := _census(func(p: Vector2) -> bool: return p.x >= 0.0 and p.y <= 40.0)
	assert_true(ground.get("deserter", 0) >= 3, "at least 3 deserters above ground (%s)" % [ground])
	assert_true(ground.get("crow", 0) >= 3, "at least 3 crows above ground (%s)" % [ground])
	for kind in ground:
		assert_true(kind in ["deserter", "spear_thrower", "crow"], "only the new ground monsters above ground, not a %s" % kind)
	var below := _census(func(p: Vector2) -> bool: return p.y > 40.0)
	for kind in OLD_KINDS:
		assert_true(below.has(kind), "a %s still lives underground" % kind)
	for kind in below:
		assert_true(kind in OLD_KINDS, "only the old monsters underground, not a %s" % kind)


func test_a_deserter_blocks_from_the_front_but_not_from_behind() -> void:
	await _room()
	var d := _spawn(DESERTER, Vector2(300, 0))  # far enough that he is not attacking yet
	await step(10)
	d.face(-1.0)  # shield towards the knight
	var full := d.health.current
	d.hurtbox.receive_hit(make_hit(world, 10.0, d.global_position + Vector2(-20, -20)))
	await step(2)
	assert_near(d.health.current, full, 0.01, "a light hit on the shield does nothing")
	d.face(-1.0)
	d.hurtbox.receive_hit(make_hit(world, 10.0, d.global_position + Vector2(20, -20)))
	await step(2)
	assert_true(d.health.current < full, "a hit in the back hurts him (%.0f of %.0f)" % [d.health.current, full])


func test_a_heavy_blow_breaks_the_deserters_guard() -> void:
	await _room()
	var d := _spawn(DESERTER, Vector2(300, 0))
	await step(10)
	d.face(-1.0)
	var full := d.health.current
	d.hurtbox.receive_hit(make_hit(world, d.guard_break_damage, d.global_position + Vector2(-20, -20)))
	await step(2)
	d.hurtbox.receive_hit(make_hit(world, 10.0, d.global_position + Vector2(-20, -20)))
	await step(2)
	assert_true(d.health.current < full, "after a guard break the next hit from the front lands")


func test_a_deserters_spear_reaches_the_knight() -> void:
	await _room()
	_spawn(DESERTER, Vector2(60, 0))
	assert_true(await _knight_gets_hurt(5.0), "the deserter walks up and thrusts")


func test_a_crow_sits_still_until_the_knight_comes_near_then_dives() -> void:
	await _room()
	var crow := _spawn(CROW, Vector2(600, -60))
	var perch := crow.global_position
	assert_true(not await _knight_gets_hurt(2.0), "a far-off crow leaves him alone")
	assert_true(crow.global_position.distance_to(perch) < 4.0, "and stays on its perch")
	crow.global_position = Vector2(100, -70)
	assert_true(await _knight_gets_hurt(5.0), "a crow he comes close to dives at him")


# ---------- Step 3: the mountain ----------

func test_the_mountain_has_rams_and_hurlers_only() -> void:
	await _load_cemetery()
	var mountain := _census(func(p: Vector2) -> bool: return p.x < 0.0)
	assert_true(mountain.get("ram", 0) >= 3, "at least 3 rams on the mountain (%s)" % [mountain])
	assert_true(mountain.get("hurler", 0) >= 2, "at least 2 hurlers on the mountain (%s)" % [mountain])
	for kind in mountain:
		assert_true(kind in ["ram", "hurler"], "only mountain monsters on the mountain, not a %s" % kind)
	var rest := _census(func(p: Vector2) -> bool: return p.x >= 0.0)
	assert_true(not rest.has("ram") and not rest.has("hurler"), "and none of them anywhere else (%s)" % [rest])


func test_a_ram_charges_far_and_fast() -> void:
	await _room()
	var ram := _spawn(RAM, Vector2(260, 0))
	assert_true(await _knight_gets_hurt(5.0), "the ram charges from 260 px away and hits him")
	assert_true(ram.chase_speed >= player.run_speed, "it outruns a walking knight (%.0f)" % ram.chase_speed)


func test_a_ram_that_hits_a_wall_is_stunned() -> void:
	await _room()
	player.global_position = Vector2(700, 0)  # 100 px from the right wall
	await step(2)
	var ram := _spawn(RAM, Vector2(450, 0))
	var seen_stunned := false
	for i in 400:
		await step(1)
		player.hurtbox.invincible = true  # he "rolls through": the ram runs on into the wall
		if ram.machine.is_in(&"Stagger"):
			seen_stunned = true
			break
	assert_true(seen_stunned, "the charge ended in the wall and left the ram staggered (open to a critical hit)")
	assert_true(ram.global_position.x > 700.0, "it ran on past where he stood (x %.0f)" % ram.global_position.x)


func test_a_hurler_throws_rocks_from_a_distance() -> void:
	await _room()
	var h := _spawn(HURLER, Vector2(200, 0))
	assert_true(await _knight_gets_hurt(6.0), "a rock hits the standing knight")
	assert_true(absf(h.global_position.x - player.global_position.x) > 120.0, "and the hurler kept its distance (x %.0f)" % h.global_position.x)


func test_a_hurlers_rock_can_be_blocked() -> void:
	await _room()
	_spawn(HURLER, Vector2(200, 0))
	await step(5)
	Input.action_press("block")
	var hurt := await _knight_gets_hurt(6.0)
	Input.action_release("block")
	assert_true(not hurt or player.health.current > player.health.max_health - 12.0, "a held shield stops (most of) the rock")


# ---------- Step 4: the bosses ----------

func _boss(id: String) -> Boss:
	for b in tree.get_nodes_in_group("boss"):
		if level.is_ancestor_of(b) and b.boss_id == id:
			return b
	return null


func _gate_of(boss: Boss) -> FogGate:
	for child in level.get_children():
		if child is FogGate and child.boss == boss:
			return child
	return null


func test_the_bell_warden_guards_the_old_gate() -> void:
	await _load_cemetery()
	var warden := _boss("bell_warden")
	assert_true(warden != null, "a boss with the id bell_warden is in the Cemetery")
	if warden == null:
		return
	assert_true(warden.display_name.contains("Bell Warden"), "it is named (%s)" % warden.display_name)
	assert_true(warden.global_position.x > 3200.0 and warden.global_position.x < 3900.0 and warden.global_position.y <= 40.0,
		"it stands in the arena before the village (%s)" % warden.global_position)
	assert_true(_gate_of(warden) != null, "a fog gate wakes it")
	assert_true(not warden.awake, "it sleeps until then")


func test_the_hellcat_waits_in_the_deep_with_the_best_chest_behind_it() -> void:
	await _load_cemetery()
	var cat := _boss("hellcat")
	assert_true(cat != null and cat.global_position.y > 600.0, "the Hellcat is deep underground")
	if cat == null:
		return
	var gate := _gate_of(cat)
	assert_true(gate != null and gate.global_position.y > 600.0, "with its own fog gate down there")
	var chest: Chest = level.get_node_or_null("ChestDeep")
	assert_true(chest != null, "the deep chest exists")
	if gate == null or chest == null:
		return
	assert_true(signf(chest.global_position.x - cat.global_position.x) == signf(cat.global_position.x - gate.global_position.x),
		"the chest is on the far side of the Hellcat from the gate (gate %.0f, cat %.0f, chest %.0f)" % [gate.global_position.x, cat.global_position.x, chest.global_position.x])
	assert_true(chest.rare_shards >= 2 and chest.ashes >= 800, "and it is the richest chest (%d ashes, %d rare)" % [chest.ashes, chest.rare_shards])


func test_the_bell_warden_fights_and_has_two_phases() -> void:
	await _room()
	var warden: Boss = load(WARDEN).instantiate()
	warden.position = Vector2(140, 0)
	world.add_child(warden)
	await step(5)
	assert_true(not await _knight_gets_hurt(1.5), "asleep, it does nothing")
	warden.wake()
	assert_true(await _knight_gets_hurt(8.0), "awake, it hits the standing knight")
	assert_true(warden.phase == 1, "phase 1 at full health")
	warden.hurtbox.receive_hit(make_hit(world, warden.health.max_health * 0.6, warden.global_position + Vector2(-20, -30)))
	await step(3)
	assert_true(warden.phase == 2, "below half health it enters phase 2")


func test_a_beaten_bell_warden_stays_beaten_and_pays() -> void:
	await _room()
	var warden: Boss = load(WARDEN).instantiate()
	warden.position = Vector2(300, 0)
	world.add_child(warden)
	await step(5)
	warden.wake()
	var rare := GameState.rare_shards
	var ashes := GameState.ashes
	for i in 12:  # bosses may shrug hits off while they roar: keep hitting
		if not is_instance_valid(warden) or warden.health.is_dead():
			break
		warden.hurtbox.receive_hit(make_hit(world, warden.health.max_health, warden.global_position + Vector2(-20, -30)))
		await step(30)
	assert_true("bell_warden" in GameState.defeated_bosses, "it is recorded as beaten")
	assert_true(GameState.rare_shards > rare and GameState.ashes >= ashes + 500, "it paid rare shards and at least 500 ashes")
	var again: Boss = load(WARDEN).instantiate()
	world.add_child(again)
	await step(3)
	assert_true(not is_instance_valid(again) or again.is_queued_for_deletion(), "a beaten warden does not come back")
