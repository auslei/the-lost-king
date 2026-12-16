extends TestCase
## Hell Beast: rooted to its spot, breath telegraph, then a volley of fireballs.
## Floor top is y = 0. Player stands at x = -200 facing right.

const ACTIONS := ["move_left", "move_right", "jump", "attack_light", "attack_heavy", "dodge", "block"]
const FIREBALL_SCRIPT := "res://scenes/enemies/fireball.gd"

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1600, 32)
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
	world.queue_free()
	await step(1)


func _beast(x: float) -> Enemy:
	var e: Enemy = load("res://scenes/enemies/hell_beast.tscn").instantiate()
	e.position = Vector2(x, 0)
	world.add_child(e)
	return e


func _fireballs() -> Array:
	var script := load(FIREBALL_SCRIPT)
	return world.get_children().filter(func(n): return n.get_script() == script and not n.is_queued_for_deletion())


func _fireball(from: Vector2, velocity: Vector2, damage := 16.0) -> Orb:
	var ball: Orb = load("res://scenes/enemies/fireball.tscn").instantiate()
	ball.setup(from, velocity, damage)
	world.add_child(ball)
	return ball


func test_beast_ignores_a_far_player() -> void:
	var e := _beast(300)  # 500 px away
	await step(200)
	assert_true(_fireballs().is_empty(), "no fireballs at a far-away player")
	assert_true(e.sprite.animation == &"idle", "just idles")
	assert_near(player.health.current, 100.0, 0.001, "no damage")


func test_beast_breathes_before_spitting() -> void:
	var e := _beast(-60)  # 140 px away: in sight
	await step(3)
	assert_true(e.sprite.animation == &"breath", "breath telegraph starts")
	assert_true(e.base_color != e.normal_color(), "glows red as a warning")
	await step(int(e.telegraph_time * 60) - 6)
	assert_true(_fireballs().is_empty(), "no fireball during the breath")
	await step(10)
	assert_true(not _fireballs().is_empty(), "fireballs after the breath")


func test_beast_spits_a_volley_of_fireballs_count() -> void:
	var e := _beast(-60)
	var spit = e.machine.get_node("Spit")
	spit.fireball_count = 2
	player.global_position.x = -500  # out of reach of the volley, but still in sight (below)
	e.detect_range = 600.0
	await step(int(e.telegraph_time * 60) + int(spit.fireball_gap * 60) * 3 + 10)
	assert_true(_fireballs().size() == 2, "exactly fireball_count fireballs (got %d)" % _fireballs().size())


func test_fireball_hurts_an_unblocking_player() -> void:
	_beast(-60)
	await step(150)
	assert_true(player.health.current < 100.0, "a fireball reached the player")


func test_blocked_fireball_only_chips() -> void:
	Input.action_press("block")
	await step(15)  # holding: past the parry window
	_fireball(Vector2(-150, -20), Vector2(-90, 0), 16.0)
	await step(40)
	assert_near(player.health.current, 100.0 - 16.0 * player.block_damage_taken, 0.001, "blocked fireball: chip damage")


func test_parried_fireball_flies_back_and_burns_the_beast() -> void:
	var e := _beast(-40)
	await step(1)
	e.set_physics_process(false)  # only our hand-made fireball this time
	var ball := _fireball(Vector2(-150, -20), Vector2(-90, 0), 16.0)
	await step(19)  # arrives at ~26 frames; press block just before
	Input.action_press("block")
	await step(15)
	assert_near(player.health.current, 100.0, 0.001, "parried: no damage")
	assert_true(is_instance_valid(ball) and ball.velocity.x > 0.0, "fireball reversed toward the beast")
	Input.action_release("block")
	await step(90)
	assert_true(e.health.current < e.health.max_health, "reflected fireball hurt the beast")


func test_beast_never_moves_from_its_spot() -> void:
	var e := _beast(-60)
	await step(2)
	var start := e.global_position
	for i in 3:
		e.hurtbox.receive_hit(make_hit(world, 5.0, e.global_position + Vector2(-20, -20)))
		await step(60)
	assert_true(e.health.current < e.health.max_health, "it was hit")
	assert_near(e.global_position.x, start.x, 0.5, "not knocked back, never walks")


func test_beast_faces_the_player_on_either_side() -> void:
	var e := _beast(-60)  # player on its left
	await step(3)
	assert_true(e.facing() < 0.0, "faces left toward the player")
	var f := _beast(-340)  # player on its right
	await step(3)
	assert_true(f.facing() > 0.0, "faces right toward the player")


func test_beast_dies_drops_ashes_and_is_removed() -> void:
	var e := _beast(300)
	await step(2)
	e.hurtbox.receive_hit(make_hit(world, e.health.max_health, e.global_position + Vector2(-10, -20)))
	assert_true(e.machine.is_in(&"Dead"), "dead")
	assert_true(drops(world).ashes == e.ashes_reward, "drops its Ashes")
	assert_true(e.ashes_reward > 30 and e.health.max_health > 60.0, "tankier and richer than a skeleton")
	await step(70)
	assert_true(not is_instance_valid(e), "removed after burning up")
