extends TestCase
## Skeleton (melee) and Ghost (ranged) behaviour against the player.
## Floor top is y = 0. Player stands at x = -200 facing right.

const ACTIONS := ["move_left", "move_right", "jump", "attack_light", "attack_heavy", "dodge", "block"]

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


func _skeleton(x: float, dormant := false) -> Enemy:
	var e: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	e.position = Vector2(x, 0)
	e.starts_dormant = dormant
	world.add_child(e)
	return e


func _ghost(pos: Vector2) -> Enemy:
	var e: Enemy = load("res://scenes/enemies/ghost.tscn").instantiate()
	e.position = pos
	world.add_child(e)
	return e


func _orb(from: Vector2, velocity: Vector2, damage := 14.0) -> Orb:
	var orb: Orb = load("res://scenes/enemies/orb.tscn").instantiate()
	orb.setup(from, velocity, damage)
	world.add_child(orb)
	return orb


func _wait_until_attacking(e: Enemy, max_frames := 120) -> void:
	for i in max_frames:
		if e.machine.is_in(&"Attack"):
			return
		await step(1)


# ---------- Skeleton ----------

func test_skeleton_patrols_when_player_is_far() -> void:
	var e := _skeleton(300)
	await step(120)
	assert_true(e.machine.is_in(&"Patrol"), "player 500 px away: keeps patrolling")
	assert_true(absf(e.position.x - 300.0) > 1.0, "it walks")
	assert_true(absf(e.position.x - 300.0) <= e.patrol_distance + 5.0, "stays near home")


func test_skeleton_chases_player_in_range() -> void:
	var e := _skeleton(-80)  # 120 px away, inside detect range
	await step(10)
	assert_true(e.machine.is_in(&"Chase"), "spots the player")
	await step(30)
	assert_true(e.position.x < -85.0, "moves toward the player")


func test_skeleton_ignores_player_far_above() -> void:
	var e := _skeleton(-80)
	player.position = Vector2(-200, -150)  # high up (no floor there, but checked on the first frames)
	await step(2)
	assert_true(e.machine.is_in(&"Patrol"), "too high above: not noticed")


func test_skeleton_winds_up_before_hitting() -> void:
	var e := _skeleton(-170)
	await _wait_until_attacking(e)
	assert_true(e.machine.is_in(&"Attack"), "close enough to attack")
	await step(int(e.telegraph_time * 60) - 6)
	assert_near(player.health.current, 100.0, 0.001, "no damage during the wind-up")
	await step(20)
	assert_near(player.health.current, 100.0 - e.attack_damage, 0.001, "the strike lands after the wind-up")


func test_light_hit_does_not_interrupt_enemy_attack() -> void:
	var e := _skeleton(-170)
	await _wait_until_attacking(e)
	e.hurtbox.receive_hit(make_hit(world, 5.0, Vector2(-200, -20)))
	assert_true(e.machine.is_in(&"Attack"), "enemies don't flinch from normal hits (poise)")


func test_parry_staggers_skeleton_and_riposte_crits() -> void:
	var e := _skeleton(-170)
	await _wait_until_attacking(e)
	await step(int(e.telegraph_time * 60) - 6)  # just before the strike
	Input.action_press("block")
	await step(12)
	assert_near(player.health.current, 100.0, 0.001, "parried: no damage")
	assert_true(e.machine.is_in(&"Stagger"), "skeleton stunned")
	Input.action_release("block")
	await step(2)
	Input.action_press("attack_light")
	await step(2)
	Input.action_release("attack_light")
	await step(25)
	assert_near(e.health.current, e.health.max_health - player.light_damage * e.critical_multiplier, 0.001, "riposte is a critical")
	assert_true(not e.machine.is_in(&"Stagger"), "riposte ends the stun")


func test_skeleton_dies_and_is_removed() -> void:
	var e := _skeleton(300)
	await step(2)
	var died := [false]
	e.died.connect(func(): died[0] = true)
	e.hurtbox.receive_hit(make_hit(world, 1000.0, Vector2(290, -20)))
	assert_true(e.machine.is_in(&"Dead"), "dead")
	assert_true(died[0], "died signal fired")
	assert_true(not e.hurtbox.receive_hit(make_hit(world, 5.0, Vector2(290, -20))), "can't be hit while dying")
	await step(40)
	assert_true(not is_instance_valid(e), "removed after the death puff")


func test_buried_skeleton_wakes_only_when_player_is_near() -> void:
	var e := _skeleton(100, true)
	await step(30)
	assert_true(e.machine.is_in(&"Dormant"), "player 300 px away: stays buried")
	assert_true(not e.hurtbox.receive_hit(make_hit(world, 5.0, Vector2(90, -20))), "can't be hit while buried")
	player.position = Vector2(30, 0)  # step close
	await step(70)  # rise animation (~0.75 s)
	assert_true(e.machine.is_in(&"Chase") or e.machine.is_in(&"Attack"), "rose and engaged")


# ---------- Ghost and orb ----------

func test_ghost_stays_idle_when_player_is_far() -> void:
	var g := _ghost(Vector2(400, -40))
	await step(200)
	var orbs := world.get_children().filter(func(n): return n is Orb)
	assert_true(orbs.is_empty(), "no shots at a far-away player")
	assert_near(player.health.current, 100.0, 0.001, "no damage")
	assert_true(absf(g.position.x - 400.0) < 5.0, "drifts in place")


func test_ghost_shoots_orb_that_hurts_player() -> void:
	_ghost(Vector2(-60, -40))
	await step(300)
	assert_true(player.health.current < 100.0, "an orb reached the player")


func test_blocked_orb_only_chips() -> void:
	Input.action_press("block")
	await step(15)  # holding: past the parry window
	_orb(Vector2(-150, -20), Vector2(-90, 0), 14.0)
	await step(40)
	assert_near(player.health.current, 100.0 - 14.0 * player.block_damage_taken, 0.001, "blocked orb: chip damage")


func test_parried_orb_flies_back_and_hurts_the_ghost() -> void:
	var g := _ghost(Vector2(-40, -20))
	await step(1)
	var orb := _orb(Vector2(-150, -20), Vector2(-90, 0), 14.0)
	await step(19)  # orb arrives at ~26 frames; press block just before
	Input.action_press("block")
	await step(15)
	assert_near(player.health.current, 100.0, 0.001, "parried: no damage")
	assert_true(is_instance_valid(orb) and orb.velocity.x > 0.0, "orb reversed toward the enemy")
	Input.action_release("block")
	await step(90)
	assert_true(g.health.current < g.health.max_health, "reflected orb hurt the ghost")


func test_orb_vanishes_when_it_hits_the_floor() -> void:
	var orb := _orb(Vector2(0, -20), Vector2(0, 100))
	await step(30)
	assert_true(not is_instance_valid(orb), "orb gone after hitting the floor")


func test_orb_keeps_flying_through_open_air() -> void:
	var orb := _orb(Vector2(300, -60), Vector2(50, 0))
	await step(30)
	assert_true(is_instance_valid(orb), "nothing hit: still flying")


# ---------- M6: rewards ----------

func _kill(e: Enemy) -> void:
	e.hurtbox.receive_hit(make_hit(world, 100000.0, e.global_position + Vector2(-10, -20)))


func test_kill_gives_ashes() -> void:
	var e := _skeleton(300)
	await step(2)
	_kill(e)
	assert_true(GameState.ashes == 0, "nothing in the wallet until picked up")
	assert_true(drops(world).ashes == 30, "skeleton drops 30 ashes")
	collect_drops(world)
	assert_true(GameState.ashes == 30, "picked up: 30 ashes")
	var g := _ghost(Vector2(400, -60))
	await step(2)
	_kill(g)
	assert_true(drops(world).ashes == 40, "ghost drops 40 more")


func test_luck_adds_ashes() -> void:
	GameState.attributes.luck = 4
	var e := _skeleton(300)
	await step(2)
	_kill(e)
	assert_true(drops(world).ashes == 36, "+4 luck = +20%: 30 → 36")


func test_hit_that_doesnt_kill_gives_nothing() -> void:
	var e := _skeleton(300)
	await step(2)
	e.hurtbox.receive_hit(make_hit(world, 5.0, Vector2(290, -20)))
	assert_true(drops(world).ashes == 0, "no ashes for a hit")


func test_normal_enemy_never_drops_shards() -> void:
	var e := _skeleton(300)
	e.shard_chance = 1.0
	e.rare_shard_chance = 1.0
	await step(2)
	_kill(e)
	var d := drops(world)
	assert_true(d.shard == 0 and d.rare_shard == 0, "shards come from elites only")


func test_elite_is_tougher_glows_and_gives_double_ashes() -> void:
	var e: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	e.elite = true
	e.position = Vector2(300, 0)
	world.add_child(e)
	var normal := _skeleton(500)
	await step(2)
	assert_near(e.health.max_health, normal.health.max_health * 2.0, 0.001, "double health")
	assert_true(e.base_color == Enemy.ELITE_TINT, "golden glow")
	_kill(e)
	assert_true(drops(world).ashes == 60, "double ashes")


func test_elite_drops_by_chance() -> void:
	var lucky: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	lucky.elite = true
	lucky.shard_chance = 1.0
	lucky.rare_shard_chance = 1.0
	lucky.position = Vector2(300, 0)
	world.add_child(lucky)
	var unlucky: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	unlucky.elite = true
	unlucky.shard_chance = 0.0
	unlucky.rare_shard_chance = 0.0
	unlucky.position = Vector2(500, 0)
	world.add_child(unlucky)
	await step(2)
	_kill(unlucky)
	var d := drops(world)
	assert_true(d.shard == 0 and d.rare_shard == 0, "0% chance: nothing")
	_kill(lucky)
	d = drops(world)
	assert_true(d.shard == 1 and d.rare_shard == 1, "100% chance: one of each")


func test_elite_keeps_its_glow_after_a_stun() -> void:
	var e: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	e.elite = true
	e.position = Vector2(300, 0)
	world.add_child(e)
	await step(2)
	e.on_parried()  # stunned: turns purple
	assert_true(e.base_color != Enemy.ELITE_TINT, "stun colour while stunned")
	await step(roundi(e.stagger_time * 60) + 5)
	assert_true(e.base_color == Enemy.ELITE_TINT, "back to gold after the stun, not white")


# ---------- Solid enemies (no walking / rolling past) ----------

## A skeleton that stands still (its brain switched off) at x.
func _statue(x: float) -> Enemy:
	var e := _skeleton(x)
	e.set_physics_process(false)
	return e


func test_walking_into_a_skeleton_stops_you() -> void:
	var e := _statue(-100)
	await step(2)
	Input.action_press("move_right")
	await step(90)
	Input.action_release("move_right")
	assert_true(player.global_position.x < e.global_position.x - 10.0, "blocked (x=%.0f)" % player.global_position.x)


func test_rolling_into_a_skeleton_stops_you() -> void:
	var e := _statue(-150)
	await step(2)
	Input.action_press("move_right")
	Input.action_press("dodge")
	await step(3)
	Input.action_release("dodge")
	await step(30)
	Input.action_release("move_right")
	assert_true(player.global_position.x < e.global_position.x - 10.0, "roll blocked (x=%.0f)" % player.global_position.x)


func test_landing_on_a_skeleton_slides_you_off() -> void:
	var e := _statue(0)
	await step(2)
	player.global_position = Vector2(2, -80)
	await step(90)
	assert_true(player.is_on_floor() and player.global_position.y > -1.0, "back on the ground")
	assert_true(absf(player.global_position.x - e.global_position.x) >= 13.0, "beside it, not on it")


func test_ghosts_buried_and_dead_enemies_dont_block() -> void:
	var g: Enemy = load("res://scenes/enemies/ghost.tscn").instantiate()
	var buried := _skeleton(100, true)
	var dying := _statue(200)
	world.add_child(g)
	await step(2)
	dying.die()
	assert_true(not g.get_collision_layer_value(3), "ghost: not solid (it flies)")
	assert_true(not buried.get_collision_layer_value(3), "buried: not solid")
	assert_true(not dying.get_collision_layer_value(3), "dying: not solid")
	assert_true(_statue(300).get_collision_layer_value(3), "a normal skeleton is solid")
	var cat: Enemy = load("res://scenes/bosses/hellcat.tscn").instantiate()
	cat.position = Vector2(500, 0)
	world.add_child(cat)
	await step(2)
	assert_true(not cat.get_collision_layer_value(3), "Hellcat: not solid (roll through its charge)")


func test_buried_skeleton_turns_solid_when_it_rises() -> void:
	var e := _skeleton(-120, true)
	await step(150)  # player is close: it rises
	assert_true(e.machine.current.name != &"Dormant", "it rose")
	assert_true(e.get_collision_layer_value(3), "now solid")


func test_skeleton_rising_under_you_waits_until_you_step_out() -> void:
	var e := _skeleton(-200, true)  # buried right under the player
	await step(2)
	e.set_physics_process(false)  # don't let it rise and attack; we flip it by hand
	e.set_solid(true)  # what Dormant does when the rise ends
	assert_true(not e.get_collision_layer_value(3), "not solid while you're inside it")
	player.global_position.x = -260
	await step(2)
	e._physics_process(1.0 / 60.0)
	assert_true(e.get_collision_layer_value(3), "solid once you've stepped out")


func test_head_against_a_wall_slides_you_off_the_other_side() -> void:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(32, 200)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(26, -100)  # left face at x = 10
	world.add_child(wall)
	var e := _statue(0)  # back to the wall
	await step(2)
	player.global_position = Vector2(4, -80)  # lands on the wall side of its head
	await step(120)
	assert_true(player.global_position.y > -1.0, "back on the ground (y=%.0f)" % player.global_position.y)
	assert_true(player.global_position.x < e.global_position.x, "slid off the open side")


func test_skeleton_landing_on_you_slides_off() -> void:
	var e := _skeleton(-198)
	e.global_position = Vector2(-198, -90)
	await step(120)
	assert_true(e.global_position.y > -1.0, "skeleton back on the ground (y=%.0f)" % e.global_position.y)
