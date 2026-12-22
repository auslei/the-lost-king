extends TestCase
## Hollowmere, the village at the right end of the Cemetery map: who lives there,
## that it's safe, and that the hidden door is reachable only by the Weaver ladder.

const CEMETERY := "res://scenes/levels/cemetery.tscn"
## Where the village starts (x px): the old road end past Ashmaw's yard.
const VILLAGE_X := 3900.0
const ACTIONS := ["move_left", "move_right", "move_up", "jump"]

var level: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)
	level.player.hurtbox.invincible = true


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	if is_instance_valid(level):
		level.queue_free()
	for c in tree.get_nodes_in_group("cutscene"):
		c.queue_free()
	await step(1)


func test_level_reaches_the_village_end() -> void:
	assert_near(level.bounds.end.x, 5600.0, 0.5, "the tiles run to the village end")
	var camera: Camera2D = level.player.get_node("Camera")
	assert_true(camera.limit_right == 5600, "camera stops at the village end (%d)" % camera.limit_right)


func test_villagers_and_shrine_are_in_the_village() -> void:
	for n in ["ElderTobin", "Mara", "Bram"]:
		var npc := level.get_node_or_null(n)
		assert_true(npc is Npc, "%s is there" % n)
		if npc:
			assert_true(npc.global_position.x > VILLAGE_X, "%s stands in the village (x %.0f)" % [n, npc.global_position.x])
	var shrine: Shrine = level.get_node("VillageShrine")
	assert_true(shrine.shrine_id == "hollowmere", "the village shrine's id")
	assert_true(shrine.global_position.x > VILLAGE_X and shrine.global_position.x < level.get_node("ElderTobin").global_position.x,
			"shrine at the village entrance, before the Elder")


func test_no_enemies_in_the_village() -> void:
	var outside := 0
	for e in level.get_children():
		if e is Enemy:
			# The catacombs run under the village: only the village itself (above ground) is safe.
			assert_true(e.global_position.x < VILLAGE_X or e.global_position.y > 100.0, "%s is outside the village (x %.0f, y %.0f)" % [e.name, e.global_position.x, e.global_position.y])
			outside += 1
	assert_true(outside > 0, "the Cemetery still has its enemies")


func test_hidden_door_is_out_of_jump_reach() -> void:
	var door: HiddenDoor = level.get_node("HiddenDoor")
	var p := level.player
	assert_true(-door.global_position.y > p.jump_height + 16.0,
			"door %.0f px up, a jump reaches %.0f" % [-door.global_position.y, p.jump_height])
	# Jump straight up under the door: you never get as high as it.
	p.global_position = Vector2(door.global_position.x, 0)
	await step(5)
	var highest := 0.0
	Input.action_press("jump")
	for i in 60:
		await step(1)
		highest = minf(highest, p.global_position.y)
	Input.action_release("jump")
	await step(30)
	assert_true(highest < -40.0, "the jump went up (top %.0f)" % highest)
	assert_true(highest > door.global_position.y, "but not up to the walkway (top %.0f)" % highest)
	assert_near(p.global_position.y, 0.0, 1.0, "back on the ground")


func test_weaver_ladder_leads_to_the_hidden_door() -> void:
	var door: HiddenDoor = level.get_node("HiddenDoor")
	var ladder: Ladder = level.get_node("WeaverLadder")
	var p := level.player
	p.global_position = Vector2(ladder.global_position.x + 3, 0)
	await step(5)
	Input.action_press("move_up")
	await step(150)  # 112 px at 70 px/s
	Input.action_release("move_up")
	await step(20)
	assert_true(p.is_on_floor(), "standing on the roof walkway")
	assert_near(p.global_position.y, door.global_position.y, 1.0, "at the door's height")
	assert_true(absf(p.global_position.x - door.global_position.x) < 80.0, "near the door")
	await _walk_to(door.global_position.x)
	await step(3)
	assert_true(door.prompt.visible, "at the door: its prompt shows")


func _walk_to(x: float) -> void:
	var p := level.player
	var action := "move_right" if x > p.global_position.x else "move_left"
	Input.action_press(action)
	for i in 120:
		await step(1)
		if absf(p.global_position.x - x) < 6.0:
			break
	Input.action_release(action)
	await step(10)
