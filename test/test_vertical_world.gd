extends TestCase
## Acceptance tests for docs/completed/vertical-world-20261223.md, step 1: one map with a
## mountain above and an underground below, slopes, chests, and a look per layer.
## The Cemetery has a `Markers` node with named Marker2D spots; the tests stand on those.
## (Developers: read-only. Only the Orchestrator changes this file, with the plan.)

const CEMETERY := "res://scenes/levels/cemetery.tscn"
const CHEST := "res://scenes/world/chest.tscn"
const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "jump", "dodge", "interact"]
const KINDS := ["skeleton", "ghost", "hell_hound", "hell_beast", "fire_skull", "dark_ghost"]

var level: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")


func after_each() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(1)


func _load() -> void:
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)


## Clears the monsters out: for the tests that are only about walking the map.
## (Bosses stay: they sleep until their fog gate is used, and the well's grate watches one.)
func _alone() -> void:
	for e in level.get_children():
		if e is Enemy and not e is Boss:
			e.queue_free()
	await step(2)


## A named spot in the level (Vector2.INF and a failed check if it is missing).
func _spot(marker: String) -> Vector2:
	var node := level.get_node_or_null("Markers/" + marker) as Node2D
	assert_true(node != null, "the level has a marker called %s" % marker)
	return node.global_position if node else Vector2.INF


func _stand_at(marker: String) -> bool:
	var at := _spot(marker)
	if at == Vector2.INF:
		return false
	level.player.global_position = at
	level.player.velocity = Vector2.ZERO
	await step(20)  # settle on the floor
	return true


# ---------- 1. Slopes ----------

func test_the_knight_walks_up_and_down_a_slope_without_jumping() -> void:
	await _load()
	await _alone()
	if not await _stand_at("SlopeFoot"):
		return
	var top := _spot("SlopeTop")
	var foot := level.player.global_position
	assert_true(top.y < foot.y - 60.0, "the slope climbs a good height")
	# The mountain is west of the start, so its slopes climb to the left; the test works either way.
	var uphill := "move_right" if top.x > foot.x else "move_left"
	var downhill := "move_left" if top.x > foot.x else "move_right"
	var way := signf(top.x - foot.x)
	assert_true(level.player.is_on_floor(), "standing at the foot")
	await step(40)
	assert_near(level.player.global_position.x, foot.x, 1.0, "he does not slide while standing still")
	Input.action_press(uphill)
	var airborne := 0
	for i in 600:
		await step(1)
		if not level.player.is_on_floor():
			airborne += 1
		if (level.player.global_position.x - top.x) * way >= 0.0:
			break
	Input.action_release(uphill)
	assert_true((level.player.global_position.x - top.x) * way >= 0.0, "holding one direction alone gets him to the top (x %d of %d)" % [level.player.global_position.x, top.x])
	assert_near(level.player.global_position.y, top.y, 12.0, "and he is at the top's height")
	assert_true(airborne <= 6, "he stayed on the ground going up (%d frames in the air)" % airborne)
	Input.action_press(downhill)
	airborne = 0
	for i in 600:
		await step(1)
		if not level.player.is_on_floor():
			airborne += 1
		if (level.player.global_position.x - foot.x) * way <= 0.0:
			break
	Input.action_release(downhill)
	assert_true((level.player.global_position.x - foot.x) * way <= 0.0, "and the other direction walks him back down")
	assert_true(airborne <= 6, "without hopping (%d frames in the air)" % airborne)


# ---------- 2. Three layers ----------

func test_the_map_has_a_mountain_and_an_underground() -> void:
	await _load()
	var peak := _spot("Peak")
	var deep := _spot("DeepHall")
	assert_true(peak.y < -1000.0, "the peak is high above the ground (y %d)" % peak.y)
	assert_true(deep.y > 600.0, "the deep hall is far below it (y %d)" % deep.y)
	var camera: Camera2D = level.player.get_node("Camera")
	assert_true(camera.limit_top <= peak.y - 200.0, "the camera can look above the peak")
	assert_true(camera.limit_bottom >= deep.y, "and down to the deep hall")
	for marker in ["Peak", "DeepHall"]:
		if await _stand_at(marker):
			assert_true(level.player.is_on_floor(), "the knight can stand at %s" % marker)
			assert_near(level.player.global_position.y, _spot(marker).y, 24.0, "right where the marker is")


# ---------- 3. Pits ----------

func test_a_pit_drops_the_knight_underground_alive() -> void:
	await _load()
	await _alone()
	var at := _spot("PitDrop")
	if at == Vector2.INF:
		return
	level.player.global_position = at
	for i in 400:
		await step(1)
		if level.player.is_on_floor():
			break
	assert_true(level.player.is_on_floor() and level.player.global_position.y > 100.0, "he lands underground (y %d)" % level.player.global_position.y)
	assert_true(not level.player.machine.is_in(&"Dead"), "alive")


func test_falling_out_of_the_bottom_still_kills() -> void:
	await _load()
	level.player.global_position = Vector2(level.bounds.get_center().x, level.bounds.end.y + level.fall_death_depth + 20.0)
	await step(3)
	assert_true(level.player.machine.is_in(&"Dead"), "below the map = dead")


# ---------- 4. Chests ----------

func _chest(setup: Dictionary) -> Node2D:
	var chest: Node2D = load(CHEST).instantiate()
	for key in setup:
		chest.set(key, setup[key])
	chest.position = _spot("SlopeFoot")
	level.add_child(chest)
	return chest


func test_a_chest_pays_its_contents_once() -> void:
	await _load()
	await _alone()
	if not ResourceLoader.exists(CHEST):
		assert_true(false, "there is a chest scene")
		return
	var sword := "res://data/weapons/greatsword.tres"
	var chest := _chest({"once_id": "test_chest", "ashes": 150, "shards": 2, "rare_shards": 1, "red_sapphires": 1, "blue_sapphires": 2, "weapon": load(sword)})
	await _stand_at("SlopeFoot")
	collect_drops(level)  # the level's own treasures lie about as pickups: bank them first
	await step(2)
	var before := {"ashes": GameState.ashes, "shards": GameState.shards, "rare": GameState.rare_shards,
			"red": GameState.sapphires.health, "blue": GameState.sapphires.mana}
	await step(30)
	assert_true(not chest.opened and GameState.ashes == before.ashes and not sword in GameState.found_weapons, "walking up to it does not open it")
	Input.action_press("interact")
	await step(3)
	Input.action_release("interact")
	await step(90)  # the lid opens, the loot spills out
	assert_true(chest.opened, "interact opens it")
	collect_drops(level)
	await step(2)
	assert_true(GameState.ashes == before.ashes + 150, "150 Ashes (%d)" % (GameState.ashes - before.ashes))
	assert_true(GameState.shards == before.shards + 2 and GameState.rare_shards == before.rare + 1, "2 shards and 1 rare shard")
	assert_true(GameState.sapphires.health == before.red + 1 and GameState.sapphires.mana == before.blue + 2, "1 red and 2 blue sapphires (%s)" % [GameState.sapphires])
	assert_true(sword in GameState.found_weapons, "and the greatsword")
	chest.open()
	await step(90)
	collect_drops(level)
	assert_true(GameState.ashes == before.ashes + 150, "opening again pays nothing")
	chest.free()
	var again := _chest({"once_id": "test_chest", "ashes": 150})
	await step(5)
	assert_true(again.opened, "after a reload it is already open")
	again.open()
	await step(90)
	collect_drops(level)
	assert_true(GameState.ashes == before.ashes + 150, "and still pays nothing")


# ---------- 5. Weapons come from chests ----------

func test_sword_and_daggers_are_in_chests() -> void:
	await _load()
	assert_true(level.player.arsenal.weapons.size() == 1 and level.player.arsenal.current().resource_path.ends_with("lance.tres"), "a new game carries only the Lance")
	var in_chests: Array[String] = []
	for child in level.get_children():
		if child.scene_file_path == CHEST and child.weapon:
			in_chests.append(child.weapon.resource_path.get_file())
		if child is Treasure:
			assert_true(child.weapon == null, "%s is not a loose weapon" % child.name)
	assert_true("daggers.tres" in in_chests and "greatsword.tres" in in_chests, "daggers and greatsword are each in a chest (%s)" % [in_chests])
	var chests := level.get_children().filter(func(c): return c.scene_file_path == CHEST)
	assert_true(chests.size() >= 5, "at least five chests (%d)" % chests.size())
	var ids := {}
	for chest in chests:
		assert_true(chest.once_id != "" and not ids.has(chest.once_id), "%s has its own once_id" % chest.name)
		ids[chest.once_id] = true


# ---------- 6. Who lives where ----------

func test_todays_monsters_live_underground() -> void:
	await _load()
	var below := {}
	for child in level.get_children():
		if not child is Enemy:
			continue
		var kind: String = child.scene_file_path.get_file().get_basename()
		if child.global_position.y > 40.0:
			below[kind] = true
		elif not child is Boss:
			# Step 1 had stop-gap skeletons up here; steps 2-3 put the new monsters in (test_vertical_monsters.gd).
			assert_true(not kind in KINDS, "%s is above ground but is one of the old monsters" % child.name)
	for kind in KINDS:
		assert_true(below.has(kind), "a %s lives underground" % kind)


# ---------- 7. Shrines ----------

func test_shrines_on_the_mountain_and_underground() -> void:
	await _load()
	var high: Shrine
	var low: Shrine
	for shrine: Shrine in level.get_children().filter(func(c): return c is Shrine):
		if shrine.global_position.y < -300.0:
			high = shrine
		if shrine.global_position.y > 100.0:
			low = shrine
	assert_true(high != null, "a shrine on the mountain")
	assert_true(low != null, "a shrine underground")
	for shrine in [high, low]:
		if shrine == null:
			continue
		GameState.shrine_id = shrine.shrine_id
		level.free()
		await _load()
		assert_near(level.player.global_position.distance_to(level._find_shrine(GameState.shrine_id).global_position), 0.0, 40.0, "the knight wakes at shrine %s" % GameState.shrine_id)
		await step(10)
		assert_true(level.player.is_on_floor(), "standing on the floor")


# ---------- 8. Look per layer ----------

func _filter() -> Dictionary:
	var shade: ShaderMaterial = (level.get_node("Atmosphere/Shade") as ColorRect).material
	return {"grey": shade.get_shader_parameter("desaturate"), "gain": shade.get_shader_parameter("gain")}


func test_underground_is_darker_and_colder_then_the_ground_is_warm_again() -> void:
	await _load()
	await _stand_at("SlopeFoot")
	await step(120)
	var ground := _filter()
	if not await _stand_at("DeepHall"):
		return
	await step(180)  # the look fades over
	var under := _filter()
	assert_true(under.grey > ground.grey + 0.2, "underground is more washed-out (%s vs %s)" % [under.grey, ground.grey])
	assert_true(under.gain < ground.gain, "and darker (%s vs %s)" % [under.gain, ground.gain])
	assert_true(not level.get_node("Fog").visible or level.get_node("Fog").modulate.a < 0.05, "no ground fog down there")
	await _stand_at("SlopeFoot")
	await step(180)
	var back := _filter()
	assert_near(back.grey, ground.grey, 0.02, "back on the ground the warm look returns")
	assert_true(level.get_node("Fog").visible and level.get_node("Fog").modulate.a > 0.95, "with its fog")


# ---------- 9. Ways between the layers ----------

func test_the_foothill_path_leads_to_the_mountain_cave_on_foot() -> void:
	await _load()
	await _alone()
	if not await _stand_at("FoothillStart"):
		return
	var cave := _spot("MountainCave")
	var way := signf(cave.x - level.player.global_position.x)  # the mountain is west of the start
	var action := "move_right" if way > 0.0 else "move_left"
	Input.action_press(action)
	for i in 1800:
		await step(1)
		if (level.player.global_position.x - cave.x) * way >= 0.0:
			break
	Input.action_release(action)
	assert_true((level.player.global_position.x - cave.x) * way >= 0.0, "holding one direction from the foothill reaches the cave (x %d of %d)" % [level.player.global_position.x, cave.x])
	assert_near(level.player.global_position.y, cave.y, 24.0, "at the cave's height")
	assert_true(cave.y < _spot("FoothillStart").y - 200.0, "which is well above the start")


## Holds Up on the well ladder from the catacombs; returns how high the knight got (y).
func _climb_the_well() -> float:
	await _alone()
	if not await _stand_at("WellBottom"):
		return INF
	var top := _spot("WellTop")
	Input.action_press("move_up")
	for i in 1500:
		await step(1)
		if level.player.global_position.y <= top.y + 2.0 and level.player.is_on_floor():
			break
	Input.action_release("move_up")
	return level.player.global_position.y


func test_the_well_ladder_climbs_back_to_the_village_once_the_warden_is_beaten() -> void:
	GameState.defeated_bosses.append("bell_warden")
	await _load()
	var top := _spot("WellTop")
	assert_true(_spot("WellBottom").y > 100.0 and top.y <= 0.0, "the well joins the underground to the village")
	var y := await _climb_the_well()
	assert_near(y, top.y, 6.0, "holding Up climbs out at the top (y %d)" % y)


func test_the_well_is_barred_while_the_warden_lives() -> void:
	await _load()
	var y := await _climb_the_well()
	assert_true(y > _spot("WellTop").y + 100.0, "a grate stops the climb well below the village (y %d)" % y)
	assert_true(level.player.global_position.x > level.get_node("FogGateEast").global_position.x, "still under the village side")
	# Beating the warden opens it, there and then.
	var warden: Boss = level.get_node("BellWarden")
	warden.health.take_damage(warden.health.max_health * 2.0)
	warden.die()
	await step(3)
	y = await _climb_the_well()
	assert_near(y, _spot("WellTop").y, 6.0, "with him beaten the well is open (y %d)" % y)
