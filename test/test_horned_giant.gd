extends TestCase
## Acceptance tests for docs/completed/quests-map-summit-epic-20261225.md: the Horned Giant's fight.
## (Developers: read-only. Only the Orchestrator changes this file, with the plan.)
## A flat floor (top y = 0); the knight stands at x = 0, the giant is placed per test.

const ACTIONS := ["move_left", "move_right", "block"]

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	_box(Rect2(-1000, 0, 2000, 32))  # the floor
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	tree.root.add_child(world)
	await step(3)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	world.queue_free()
	await step(1)
	clear_audio()


## A solid block (floor or wall).
func _box(box: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = box.size
	shape.shape = rect
	shape.position = box.position + box.size / 2.0
	body.add_child(shape)
	world.add_child(body)


const GIANT := "res://scenes/bosses/horned_giant.tscn"


func _giant(x: float) -> Boss:
	var there := ResourceLoader.exists(GIANT)
	assert_true(there, "scenes/bosses/horned_giant.tscn exists")
	if not there:
		return null
	var g: Boss = load(GIANT).instantiate()
	g.position = Vector2(x, 0)
	world.add_child(g)
	await step(2)
	return g


func _doing(x: float, move: StringName, phase := 1) -> Boss:
	var g := await _giant(x)
	if g:
		g.awake = true
		g.phase = phase
		g.machine.change_to(move)
	return g


func test_he_is_a_boss_of_his_own() -> void:
	var g := await _giant(300)
	if g == null:
		return
	assert_true(g.boss_id == "horned_giant" and g.display_name == "The Horned Giant", "id and name")
	assert_true(not g.awake and g.hurtbox.invincible, "asleep, he can't be chipped from outside")
	g.wake()
	await step(5)
	assert_true(not g.hurtbox.invincible, "awake, he can be hurt")


func test_a_charge_into_a_wall_stuns_him() -> void:
	player.global_position = Vector2(-60, 0)
	_box(Rect2(-332, -200, 32, 200))
	var g := await _doing(200, &"Charge")
	if g == null:
		return
	player.hurtbox.invincible = true
	var hit_wall := false
	for i in 400:
		await step(1)
		if g.machine.is_in(&"Stagger"):
			hit_wall = true
			break
	assert_true(hit_wall, "he runs into the wall and is stunned")
	await step(30)
	assert_true(g.machine.is_in(&"Stagger"), "long enough to be punished")


func test_a_charge_hurts_and_gives_a_warning_first() -> void:
	var g := await _doing(200, &"Charge")
	if g == null:
		return
	var full := player.health.current
	await step(20)
	assert_true(player.health.current == full and g.global_position.x > 190.0, "first a wind-up on the spot")
	await step(200)
	assert_true(player.health.current < full, "then the horns hurt")


func test_the_slam_hurts_close_up_only() -> void:
	var g := await _doing(45, &"Slam")
	if g == null:
		return
	var full := player.health.current
	await step(180)
	assert_true(player.health.current < full, "close: it hurts")


func test_a_thrown_boulder_reaches_a_far_knight() -> void:
	var g := await _doing(260, &"Throw")
	if g == null:
		return
	var full := player.health.current
	await step(260)
	assert_true(player.health.current < full, "the boulder hits a knight who stands still")


func test_half_health_brings_phase_two_with_falling_rocks() -> void:
	var g := await _doing(300, &"Stalk")
	if g == null:
		return
	assert_true(g.tempo() == 1.0, "normal speed at first")
	g.hurtbox.receive_hit(make_hit(world, g.health.max_health * 0.55, g.global_position + Vector2(-20, -30)))
	await step(3)
	assert_true(g.phase == 2 and g.machine.is_in(&"Roar") and g.tempo() > 1.0, "phase 2: a roar, then faster")
	await step(120)
	g.machine.change_to(&"Rockfall")
	var full := player.health.current
	var seen := 0
	for i in 300:
		seen = maxi(seen, world.get_children().filter(func(c): return c is Rock).size())
		await step(1)
	assert_true(seen >= 3, "several rocks fall (%d at once)" % seen)
	assert_true(player.health.current < full, "one of them falls where the knight stands")


func test_beaten_he_pays_and_never_comes_back() -> void:
	var g := await _doing(200, &"Stalk")
	if g == null:
		return
	var rare: int = GameState.rare_shards
	g.die()
	await step(5)
	assert_true("horned_giant" in GameState.defeated_bosses and GameState.rare_shards > rare, "beaten and paid")
	var again: Boss = load(GIANT).instantiate()
	world.add_child(again)
	await step(3)
	assert_true(not is_instance_valid(again), "gone for good")


func test_a_whole_fight_runs_without_getting_stuck() -> void:
	_box(Rect2(-332, -200, 32, 200))
	_box(Rect2(332, -200, 32, 200))
	var g := await _giant(200)
	if g == null:
		return
	player.hurtbox.invincible = true
	g.wake()
	var used := {}
	for i in 3600:  # one minute
		await step(1)
		used[g.machine.current.name] = true
		if i == 1500:
			g.hurtbox.receive_hit(make_hit(world, g.health.max_health * 0.55, g.global_position + Vector2(-20, -30)))
		if i % 300 == 0:
			player.global_position.x = -player.global_position.x + (120.0 if i % 600 == 0 else -120.0)
	for move in [&"Charge", &"Slam", &"Throw", &"Rockfall"]:
		assert_true(used.has(move), "he used %s (%s)" % [move, used.keys()])
