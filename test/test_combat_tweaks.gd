extends TestCase
## Acceptance tests for docs/plans/combat-tweaks-20261218.md:
## pass-through ledges in the Cemetery, the light → heavy combo, the dagger knife throw.
## Combat world: floor top is y = 0, player at x = -200 facing right.

const ACTIONS := ["attack_light", "attack_heavy", "weapon_skill", "jump", "move_down"]
const CEMETERY := "res://scenes/levels/cemetery.tscn"
## The three floating ledges: [node name, first tile x, tile row, width in tiles].
const LEDGES := [["PlatformLedge1", 86, -4, 6], ["PlatformLedge2", 93, -7, 5], ["PlatformLedge3", 108, -4, 5]]

var world: Node2D
var player: Player
var level: Level


func before_each() -> void:
	carry_all_weapons()
	world = Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(800, 32)
	shape.shape = rect
	shape.position = Vector2(0, 16)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(-200, 0)
	world.add_child(player)
	tree.root.add_child(world)
	await step(5)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	if is_instance_valid(world):
		world.queue_free()
	if is_instance_valid(level):
		level.queue_free()
	level = null
	await step(1)


func _press(action: String) -> void:
	Input.action_press(action)
	await step(2)
	Input.action_release(action)


func _dummy_at(x: float) -> TrainingDummy:
	var dummy: TrainingDummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(x, 0)
	world.add_child(dummy)
	return dummy


func _damage_taken(dummy: TrainingDummy) -> float:
	return dummy.health.max_health - dummy.health.current


func _wait_for_move(max_frames := 200) -> void:
	for i in max_frames:
		if player.machine.is_in(&"Move"):
			return
		await step(1)


# ---------- 1. Ledges ----------

func _load_cemetery() -> void:
	world.queue_free()  # the combat world isn't needed here
	GameState.set_flag("intro_seen")
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)


func test_floating_ledges_are_one_way_platforms_not_ground() -> void:
	await _load_cemetery()
	for l in LEDGES:
		var node := level.get_node_or_null(l[0]) as OneWayPlatform
		assert_true(node != null, "%s is a OneWayPlatform" % l[0])
		if node:
			assert_true(node.position == Vector2(l[1] * 16, l[2] * 16), "%s sits where the tiles were (%s)" % [l[0], node.position])
			assert_true(node.width_tiles == l[3], "%s is %d tiles wide" % [l[0], l[3]])
		for i in l[3]:
			assert_true(level.ground.get_cell_source_id(Vector2i(l[1] + i, l[2])) == -1,
				"no solid Ground tile left at (%d, %d)" % [l[1] + i, l[2]])


func test_jump_up_through_a_ledge_and_drop_back_down() -> void:
	await _load_cemetery()
	var p := level.player
	for e in level.get_children():
		if e is Enemy:
			e.queue_free()  # nobody gets in the way
	var top := -4 * 16.0
	p.global_position = Vector2(88.5 * 16, 0)  # on the ground under ledge 1 (ground top is y = 0)
	p.velocity = Vector2.ZERO
	await step(10)
	assert_near(p.global_position.y, 0.0, 1.0, "starts on the ground under the ledge")
	Input.action_press("jump")
	await step(40)
	Input.action_release("jump")
	await step(50)
	assert_near(p.global_position.y, top, 1.0, "jumped up through the ledge and landed on top")
	Input.action_press("move_down")
	await _press("jump")
	await step(40)
	Input.action_release("move_down")
	assert_near(p.global_position.y, 0.0, 1.0, "Down + Jump dropped back to the ground")


# ---------- 2. Light → heavy combo ----------

func test_heavy_pressed_during_a_light_deals_double() -> void:
	var dummy := _dummy_at(-170)
	var light := player.light_damage
	var heavy := player.heavy_damage
	await _press("attack_light")
	await step(6)
	await _press("attack_heavy")  # queued while the light swing is still going
	await step(10)
	await _wait_for_move()
	assert_near(_damage_taken(dummy), light + 2.0 * heavy, 0.001, "light + double heavy")


func test_heavy_just_after_a_light_deals_double() -> void:
	var dummy := _dummy_at(-170)
	var light := player.light_damage
	var heavy := player.heavy_damage
	await _press("attack_light")
	await step(3)
	await _wait_for_move()
	await step(12)  # 0.2 s after the light ended: inside the 0.4 s window
	await _press("attack_heavy")
	await step(10)
	await _wait_for_move()
	assert_near(_damage_taken(dummy), light + 2.0 * heavy, 0.001, "light + double heavy")


func test_heavy_after_the_window_is_normal() -> void:
	var dummy := _dummy_at(-170)
	var light := player.light_damage
	var heavy := player.heavy_damage
	await _press("attack_light")
	await step(3)
	await _wait_for_move()
	await step(40)  # 0.67 s: too late
	await _press("attack_heavy")
	await step(10)
	await _wait_for_move()
	assert_near(_damage_taken(dummy), light + heavy, 0.001, "no combo after the window")


func test_heavy_alone_is_normal() -> void:
	var dummy := _dummy_at(-170)
	await _press("attack_heavy")
	await step(10)
	await _wait_for_move()
	assert_near(_damage_taken(dummy), player.heavy_damage, 0.001, "a lone heavy is not doubled")


# ---------- 3. Knife throw ----------

func _equip_daggers() -> void:
	while player.weapon().display_name != "Twin Daggers":
		player.arsenal.switch_next()


func test_dagger_skill_throws_a_knife_that_hits_far_away_once() -> void:
	var dummy := _dummy_at(-50)  # 150 px away: far outside any swing
	_equip_daggers()
	assert_true(player.weapon().skill == "throw", "the daggers' skill is the throw")
	player.focus.gain(100.0)
	await _press("weapon_skill")
	await step(3)
	assert_true(tree.get_nodes_in_group("player_knife").size() == 1, "one knife in the air")
	await step(80)
	assert_near(_damage_taken(dummy), player.skill_damage, 0.001, "the knife hit once, for skill damage")
	assert_true(tree.get_nodes_in_group("player_knife").is_empty(), "the knife is gone after hitting")
	assert_true(player.machine.is_in(&"Move"), "back to Move")
