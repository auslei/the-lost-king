extends TestCase
## M7: the Hellcat boss, fire, the fog gate and the boss bar.
## A flat floor (top y = 0); player at x = 0, hellcat placed per test.

const ACTIONS := ["interact", "move_left", "move_right", "block"]

var world: Node2D
var player: Player


func before_each() -> void:
	carry_all_weapons()
	world = Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(2000, 32)
	shape.shape = rect
	shape.position = Vector2(0, 16)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	tree.root.add_child(world)
	await step(3)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	world.queue_free()
	await step(1)


func _cat(x: float) -> Hellcat:
	var c: Hellcat = load("res://scenes/bosses/hellcat.tscn").instantiate()
	c.position = Vector2(x, 0)
	world.add_child(c)
	return c


func _hit(e: Enemy, damage: float) -> void:
	e.hurtbox.receive_hit(make_hit(world, damage, e.global_position + Vector2(-20, -20)))


## Runs up to `frames` steps; true if the boss was ever in `state`.
func _was_in(e: Enemy, state: StringName, frames: int) -> bool:
	for i in frames:
		await step(1)
		if e.machine.is_in(state):
			return true
	return false


# ---------- Waking and phases ----------

func test_asleep_until_woken() -> void:
	var c := _cat(120)
	await step(60)
	assert_true(c.machine.is_in(&"Asleep"), "sleeps with the player nearby")
	assert_near(c.position.x, 120.0, 0.5, "doesn't move")
	var woke := [false]
	c.woke.connect(func(): woke[0] = true)
	c.wake()
	assert_true(woke[0] and c.awake, "woke signal")
	assert_true(c.machine.is_in(&"Stalk"), "starts stalking")


func test_phase_two_at_half_health() -> void:
	var c := _cat(200)
	c.wake()
	await step(2)
	_hit(c, c.health.max_health * 0.4)
	assert_true(c.phase == 1, "60% health: still phase 1")
	_hit(c, c.health.max_health * 0.15)
	assert_true(c.phase == 2, "45% health: phase 2")
	assert_true(c.machine.is_in(&"Roar"), "roars")
	assert_true(c.hurtbox.invincible, "can't be hurt while roaring")
	assert_near(c.tempo(), c.phase_two_tempo, 0.001, "faster")
	await step(60)
	assert_true(not c.hurtbox.invincible and not c.machine.is_in(&"Roar"), "roar ends")


func test_phase_one_never_charges() -> void:
	var c := _cat(300)  # far away: pounce range
	c.charge_chance = 1.0
	c.wake()
	assert_true(not await _was_in(c, &"Charge", 150), "no charge in phase 1")


func test_phase_two_charges_and_leaves_fire() -> void:
	var c := _cat(300)
	c.charge_chance = 1.0
	c.wake()
	c.phase = 2
	assert_true(await _was_in(c, &"Charge", 120), "charges when far in phase 2")
	await step(50)
	var fires := world.get_children().filter(func(n): return n is FireTrail)
	assert_true(fires.size() >= 2, "fire left behind (%d patches)" % fires.size())


func test_pounce_lands_near_where_the_player_stood() -> void:
	var c := _cat(200)
	c.awake = true
	c.machine.change_to(&"Pounce")
	await step(int(c.telegraph_time * 60) + 50)
	assert_near(c.position.x, 0.0, 40.0, "landed on the player's spot")


func test_swipe_hurts_in_range() -> void:
	var c := _cat(40)
	c.awake = true
	c.machine.change_to(&"Swipe")
	await step(60)
	assert_true(player.health.current < player.health.max_health, "claws connect")


func test_parry_staggers_the_boss() -> void:
	var c := _cat(200)
	c.wake()
	c.on_parried()
	assert_true(c.machine.is_in(&"Stagger"), "stunned")


# ---------- Fire ----------

func test_fire_burns_then_dies_down() -> void:
	FireTrail.spawn(world, Vector2(0, 0), 8.0, 1.0)
	await step(5)
	assert_near(player.health.current, player.health.max_health - 8.0, 0.001, "burns once on contact")
	await step(70)
	var fires := world.get_children().filter(func(n): return n is FireTrail)
	assert_true(fires.is_empty(), "gone after its life")


func test_fire_away_from_player_does_nothing() -> void:
	FireTrail.spawn(world, Vector2(200, 0), 8.0, 1.0)
	await step(30)
	assert_near(player.health.current, player.health.max_health, 0.001, "no burn from afar")


# ---------- Defeat ----------

func test_defeat_gives_rewards_and_weapon_and_saves() -> void:
	var c := _cat(200)
	c.wake()
	await step(2)
	_hit(c, 100000.0)
	assert_true("hellcat" in GameState.defeated_bosses, "recorded as beaten")
	assert_true(GameState.rare_shards == 2 and GameState.ashes == 400, "paid at once: 2 rare shards, 400 ashes")
	assert_true(drops(world).ashes == 0, "nothing left on the ground to lose")
	assert_true(player.arsenal.weapons.size() == 4, "scythe added to the arsenal")
	assert_true(player.arsenal.weapons[3].display_name == "Hellfang Scythe", "it's the scythe")
	GameState.reset()
	GameState.load_game()
	assert_true("hellcat" in GameState.defeated_bosses, "saved")
	assert_true("res://data/weapons/hellfang_scythe.tres" in GameState.found_weapons, "weapon saved")


func test_beaten_boss_stays_dead_and_weapon_stays() -> void:
	GameState.defeated_bosses.append("hellcat")
	GameState.found_weapons.append("res://data/weapons/hellfang_scythe.tres")
	var c := _cat(200)
	var again: Player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(again)
	await step(1)
	assert_true(not is_instance_valid(c), "boss removed on load")
	assert_true(again.arsenal.weapons.size() == 4, "scythe carried by a fresh player")


# ---------- Fog gate + boss bar (in the real Arena) ----------

func _arena() -> Level:
	world.queue_free()
	await step(1)
	GameState.set_flag("intro_seen")  # skip the intro cutscene
	var arena: Level = load("res://scenes/levels/arena.tscn").instantiate()
	world = Node2D.new()  # after_each frees this
	world.add_child(arena)
	tree.root.add_child(world)
	await step(3)
	return arena


func test_gate_lets_you_in_wakes_boss_and_locks_you_in() -> void:
	var arena := await _arena()
	var gate: FogGate = arena.get_node("FogGate")
	var cat: Hellcat = arena.get_node("Hellcat")
	var p := arena.player
	p.global_position = Vector2(gate.global_position.x - 20, 0)
	await step(3)
	assert_true(gate.prompt.visible, "prompt at the gate")
	Input.action_press("interact")
	await step(2)
	Input.action_release("interact")
	assert_true(p.global_position.x > gate.global_position.x, "walked through")
	assert_true(cat.awake, "boss woke")
	assert_true(arena.hud.boss_box.visible, "boss bar shown")
	assert_true(arena.hud.boss_name.text == cat.display_name, "with its name")
	Input.action_press("move_left")
	await step(40)
	assert_true(p.global_position.x > gate.global_position.x, "can't walk back out")


func test_gate_wall_blocks_before_entering() -> void:
	var arena := await _arena()
	var gate: FogGate = arena.get_node("FogGate")
	arena.player.global_position = Vector2(gate.global_position.x - 40, 0)
	Input.action_press("move_right")
	await step(60)
	assert_true(arena.player.global_position.x < gate.global_position.x, "fog is solid without pressing E")


func test_boss_death_hides_bar_and_removes_gate() -> void:
	var arena := await _arena()
	var gate: FogGate = arena.get_node("FogGate")
	var cat: Hellcat = arena.get_node("Hellcat")
	gate.enter()
	await step(2)
	_hit(cat, 100000.0)
	await step(2)
	assert_true(not arena.hud.boss_box.visible, "boss bar hidden")
	assert_true(not is_instance_valid(gate), "fog gone")


func test_after_defeat_arena_has_no_boss_or_gate() -> void:
	GameState.defeated_bosses.append("hellcat")
	var arena := await _arena()
	assert_true(arena.get_node_or_null("Hellcat") == null, "no boss")
	assert_true(arena.get_node_or_null("FogGate") == null, "no fog gate")


# ---------- Review fixes ----------

func test_riposte_that_crosses_half_still_roars() -> void:
	var c := _cat(200)
	c.wake()
	await step(2)
	_hit(c, c.health.max_health * 0.48)  # 52% left
	c.on_parried()
	_hit(c, 10.0)  # critical x3 = 30 → below half
	assert_true(c.phase == 2, "phase 2")
	assert_true(c.machine.is_in(&"Roar"), "the roar isn't skipped by the riposte")


func test_fire_cannot_be_blocked_or_parried() -> void:
	Input.action_press("block")
	await step(3)  # fresh press: parry window open
	FireTrail.spawn(world, Vector2(10, 0), 8.0, 1.0)
	await step(3)
	Input.action_release("block")
	assert_near(player.health.current, player.health.max_health - 8.0, 0.001, "full burn, no block/parry")
	assert_near(player.focus.current, 0.0, 0.001, "no Focus from fire")


func test_sleeping_boss_cannot_be_hurt() -> void:
	var c := _cat(200)
	await step(2)
	c.hurtbox.receive_hit(make_hit(world, 40.0, Vector2(100, -20)))
	assert_near(c.health.current, c.health.max_health, 0.001, "asleep: no damage")
	c.wake()
	c.hurtbox.receive_hit(make_hit(world, 40.0, Vector2(100, -20)))
	assert_true(c.health.current < c.health.max_health, "awake: it can be hurt")
