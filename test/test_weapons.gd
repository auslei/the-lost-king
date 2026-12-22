extends TestCase
## M5: weapons (Weapon data + Arsenal), the Focus bar, and weapon skills.
## Floor top is y = 0. Player stands at x = -200 facing right.

const ACTIONS := ["attack_light", "attack_heavy", "weapon_skill", "switch_weapon", "block"]

var world: Node2D
var player: Player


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
	world.queue_free()
	await step(1)


func _press(action: String) -> void:
	Input.action_press(action)
	await step(2)
	Input.action_release(action)


func _dummy_at(x: float, attack_interval := 0.0) -> TrainingDummy:
	var dummy: TrainingDummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(x, 0)
	if attack_interval > 0.0:
		dummy.attacks = true
		dummy.attack_interval = attack_interval
	world.add_child(dummy)
	return dummy


func _damage_taken(dummy: TrainingDummy) -> float:
	return dummy.health.max_health - dummy.health.current


## Switch to the weapon whose skill is `skill` (charge, slam or throw).
func _equip(skill: String) -> void:
	while player.weapon().skill != skill:
		player.arsenal.switch_next()


# ---------- Focus component ----------

func test_focus_starts_empty_and_caps_at_max() -> void:
	var f := Focus.new()
	tree.root.add_child(f)
	assert_near(f.current, 0.0, 0.001, "starts empty")
	f.gain(70.0)
	f.gain(70.0)
	assert_near(f.current, f.max_focus, 0.001, "never above max")
	f.free()


func test_focus_spend_needs_the_full_cost() -> void:
	var f := Focus.new()
	tree.root.add_child(f)
	var refusals := [0]
	f.refused.connect(func(): refusals[0] += 1)
	f.gain(25.0)
	assert_true(not f.try_spend(30.0), "25 < 30: refused")
	assert_near(f.current, 25.0, 0.001, "refusal spends nothing")
	assert_true(refusals[0] == 1, "refusal is signalled (HUD flash)")
	assert_true(f.try_spend(20.0), "20 <= 25: allowed")
	assert_near(f.current, 5.0, 0.001, "cost taken")
	f.free()


# ---------- Arsenal: switching and upgrades ----------

func test_switch_cycles_and_wraps() -> void:
	var a := player.arsenal
	var first := a.current()
	a.switch_next()
	assert_true(a.current() != first, "switched to another weapon")
	a.switch_next()
	a.switch_next()
	assert_true(a.current() == first, "three switches wraps back to the first")


func test_upgrade_pays_shards_and_raises_level() -> void:
	var a := player.arsenal
	var w := a.current()
	GameState.shards = 5
	assert_true(a.try_upgrade(w), "1 shard is affordable")
	assert_true(a.level_of(w) == 1, "now +1")
	assert_true(GameState.shards == 4, "paid 1 shard")
	assert_true(a.upgrade_cost(w) == 2, "next level costs 2")


func test_upgrade_refused_when_too_poor() -> void:
	var a := player.arsenal
	var w := a.current()
	GameState.shards = 0
	assert_true(not a.try_upgrade(w), "no shards: refused")
	assert_true(a.level_of(w) == 0 and GameState.shards == 0, "nothing changed")


func test_upgrade_stops_at_max_level() -> void:
	var a := player.arsenal
	var w := a.current()
	GameState.shards = 100
	GameState.rare_shards = 100
	for i in 5:
		assert_true(a.try_upgrade(w), "upgrade %d allowed" % (i + 1))
	assert_true(a.level_of(w) == 5, "+5 reached")
	assert_true(a.upgrade_cost(w) == -1, "no next level")
	assert_true(not a.try_upgrade(w), "+6 refused")
	assert_true(GameState.shards == 100 - 6, "+0 to +3 costs 6 shards (1+2+3)")
	assert_true(GameState.rare_shards == 100 - 3, "+3 to +5 costs 3 rare shards (1+2)")


func test_from_plus_three_only_rare_shards_work() -> void:
	var a := player.arsenal
	var w := a.current()
	GameState.shards = 6
	for i in 3:
		a.try_upgrade(w)
	assert_true(a.level_of(w) == 3, "+3 with normal shards")
	assert_true(a.needs_rare(w), "next level needs rare shards")
	GameState.shards = 50
	assert_true(not a.try_upgrade(w), "normal shards can't buy +4")
	assert_true(GameState.shards == 50 and a.level_of(w) == 3, "nothing spent")
	GameState.rare_shards = 1
	assert_true(a.try_upgrade(w), "one rare shard buys +4")
	assert_true(GameState.rare_shards == 0 and a.level_of(w) == 4, "rare shard spent")


func test_weapon_progress_survives_a_new_player() -> void:
	GameState.shards = 1
	player.arsenal.switch_next()
	player.arsenal.try_upgrade(player.weapon())
	var again: Player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(again)
	assert_true(again.weapon().display_name == "Greatsword", "same weapon in hand after a reload")
	assert_true(again.arsenal.level_of(again.weapon()) == 1, "same level after a reload")


func test_upgrade_level_is_per_weapon() -> void:
	var a := player.arsenal
	GameState.shards = 10
	a.try_upgrade(a.current())
	a.switch_next()
	assert_true(a.level_of(a.current()) == 0, "other weapon still +0")


func test_upgrade_scales_damage() -> void:
	var a := player.arsenal
	var base := player.weapon().light_damage
	GameState.shards = 10
	a.try_upgrade(a.current())
	a.try_upgrade(a.current())
	assert_near(player.light_damage, base * 1.2, 0.001, "+2 = 120% damage")
	assert_near(player.skill_damage, player.weapon().skill_damage * 1.2, 0.001, "skills scale too")


func test_upgraded_weapon_hits_harder() -> void:
	var dummy := _dummy_at(-170)
	GameState.shards = 10
	player.arsenal.try_upgrade(player.weapon())
	await step(2)
	await _press("attack_light")
	await step(40)
	assert_near(_damage_taken(dummy), player.weapon().light_damage * 1.1, 0.001, "+1 hit deals 110%")


# ---------- Weapons in play ----------

func test_switch_key_changes_weapon_and_damage() -> void:
	var dummy := _dummy_at(-170)
	await _press("switch_weapon")
	assert_true(player.weapon().display_name == "Greatsword", "Q switched to the greatsword")
	await step(2)
	await _press("attack_light")
	await step(60)  # greatsword swings slowly
	assert_near(_damage_taken(dummy), player.weapon().light_damage, 0.001, "greatsword damage, not lance")


func test_no_switching_mid_swing() -> void:
	await _press("attack_light")
	await _press("switch_weapon")
	assert_true(player.weapon().display_name == "Lance", "still the lance during the swing")


func test_reach_follows_weapon() -> void:
	var shape := player.hitbox_shape()
	for i in 3:
		var right_edge: float = shape.position.x + shape.shape.size.x / 2.0
		assert_near(right_edge, player.weapon().reach, 0.001, "%s hit zone ends at its reach" % player.weapon().display_name)
		player.arsenal.switch_next()


func test_daggers_too_short_where_greatsword_reaches() -> void:
	var dummy := _dummy_at(-150)  # 50 px away
	_equip("throw")
	await step(2)
	await _press("attack_light")
	await step(30)
	assert_near(_damage_taken(dummy), 0.0, 0.001, "daggers don't reach 50 px")
	_equip("slam")
	await step(2)
	await _press("attack_light")
	await step(60)
	assert_near(_damage_taken(dummy), player.light_damage, 0.001, "greatsword does")


# ---------- Earning Focus ----------

func test_landing_a_hit_fills_focus() -> void:
	_dummy_at(-170)
	await step(2)
	await _press("attack_light")
	await step(40)
	assert_near(player.focus.current, player.focus_per_hit, 0.001, "one hit = focus_per_hit")


func test_missing_earns_no_focus() -> void:
	await _press("attack_light")
	await step(40)
	assert_near(player.focus.current, 0.0, 0.001, "hitting air earns nothing")


func test_parry_fills_focus() -> void:
	_dummy_at(-170, 0.5)
	await step(27)  # the dummy swings at 0.5 s; press block just before
	Input.action_press("block")
	await step(8)
	assert_near(player.focus.current, player.focus_per_parry, 0.001, "parry = focus_per_parry")


# ---------- Skills ----------

func test_skill_refused_without_focus() -> void:
	await _press("weapon_skill")
	await step(1)
	assert_true(not player.machine.is_in(&"Skill"), "empty Focus: no skill")


func test_charge_dashes_invincible_and_hits() -> void:
	var dummy := _dummy_at(-150)
	player.focus.gain(100.0)
	var start_x := player.position.x
	await _press("weapon_skill")
	assert_true(player.machine.is_in(&"Skill"), "skill started")
	assert_true(player.hurtbox.invincible, "invincible while charging")
	assert_near(player.focus.current, 100.0 - player.weapon().skill_focus_cost, 0.001, "Focus paid")
	await step(30)
	assert_true(player.machine.is_in(&"Move"), "back to Move")
	assert_true(not player.hurtbox.invincible, "invincibility ends")
	assert_true(player.position.x > start_x + 20.0, "dashed forward")
	assert_near(_damage_taken(dummy), player.skill_damage, 0.001, "one charge hit")
	assert_near(player.focus.current, 100.0 - player.weapon().skill_focus_cost, 0.001, "skill hits earn no Focus")


func test_slam_hits_both_sides() -> void:
	var behind := _dummy_at(-240)
	var front := _dummy_at(-160)
	_equip("slam")
	player.focus.gain(100.0)
	await _press("weapon_skill")
	await step(50)  # the slam takes 45 steps; a hit-stop can hold the clock a step or two
	assert_near(_damage_taken(behind), player.skill_damage, 0.001, "slam hits behind")
	assert_near(_damage_taken(front), player.skill_damage, 0.001, "and in front")
	assert_true(player.machine.is_in(&"Move"), "back to Move")


func _knives() -> Array:
	return tree.get_nodes_in_group("player_knife")


func test_knife_flies_the_way_you_face_and_costs_focus() -> void:
	_equip("throw")
	player.body.scale.x = -1.0  # face left
	player.focus.gain(100.0)
	await _press("weapon_skill")
	await step(3)
	assert_near(player.focus.current, 100.0 - player.weapon().skill_focus_cost, 0.001, "Focus paid")
	assert_true(_knives().size() == 1 and _knives()[0].velocity.x < 0.0, "the knife flies left")
	assert_true(_knives()[0].global_position.x < player.global_position.x, "and starts in front of you")


func test_knife_vanishes_on_a_wall() -> void:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 200)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(-100, -100)
	world.add_child(wall)
	var beyond := _dummy_at(-40)  # behind the wall
	_equip("throw")
	player.focus.gain(100.0)
	await _press("weapon_skill")
	await step(60)
	assert_true(_knives().is_empty(), "the knife stopped at the wall")
	assert_near(_damage_taken(beyond), 0.0, 0.001, "nothing behind the wall was hit")


func test_knife_hits_a_low_hound() -> void:
	var hound: Enemy = load("res://scenes/enemies/hell_hound.tscn").instantiate()
	hound.position = Vector2(-100, 0)
	world.add_child(hound)
	_equip("throw")
	player.focus.gain(100.0)
	await _press("weapon_skill")
	await step(30)
	assert_true(hound.health.current < hound.health.max_health, "the knife flies low enough to hit a hound")


func test_knife_vanishes_at_the_end_of_its_range() -> void:
	var far := _dummy_at(-200 + player.knife_range + 60.0)
	_equip("throw")
	player.focus.gain(100.0)
	await _press("weapon_skill")
	await step(90)
	assert_true(_knives().is_empty(), "the knife is gone")
	assert_near(_damage_taken(far), 0.0, 0.001, "a mob beyond the range is not hit")


func test_knife_hits_only_the_first_mob() -> void:
	var first := _dummy_at(-120)
	var second := _dummy_at(-60)
	_equip("throw")
	player.focus.gain(100.0)
	await _press("weapon_skill")
	await step(80)
	assert_near(_damage_taken(first), player.skill_damage, 0.001, "first mob hit")
	assert_near(_damage_taken(second), 0.0, 0.001, "the knife did not fly on")
	assert_near(player.focus.current, 100.0 - player.weapon().skill_focus_cost, 0.001, "a knife hit earns no Focus")


func test_unknown_skill_name_does_not_get_stuck() -> void:
	var broken: Weapon = player.weapon().duplicate()
	broken.skill = "typo"
	player.arsenal.weapons[0] = broken
	player.focus.gain(100.0)
	await _press("weapon_skill")
	await step(3)
	assert_true(player.machine.is_in(&"Move"), "falls back to Move")


func test_bad_found_weapon_path_is_skipped() -> void:
	GameState.found_weapons = ["res://scenes/player/player.tscn", "res://nope.tres"]
	var again: Player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(again)
	assert_true(again.arsenal.weapons.size() == 1, "only real weapons are added: just the starting Lance")


func test_held_weapon_unknown_falls_back_to_first() -> void:
	GameState.held_weapon = "res://data/weapons/removed_weapon.tres"
	assert_true(player.weapon() == player.arsenal.weapons[0], "missing weapon → first one")
	GameState.held_weapon = "res://data/weapons/daggers.tres"
	assert_true(player.weapon().display_name == "Twin Daggers", "known weapon found by its file")
