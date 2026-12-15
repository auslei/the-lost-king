extends TestCase
## M6: GameState — Ashes, character levels, attributes, dropped Ashes, save/load.
## (The runner resets GameState and points it at a test save file before each test.)

var world: Node2D


func before_each() -> void:
	world = Node2D.new()
	tree.root.add_child(world)


func after_each() -> void:
	world.queue_free()
	await step(1)


func _new_player() -> Player:
	var p: Player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(p)
	return p


# ---------- Levels ----------

func test_level_cost_grows_each_level() -> void:
	assert_true(GameState.level_cost() == 100, "level 1 → 2 costs 100")
	GameState.level = 2
	assert_true(GameState.level_cost() == 120, "level 2 → 3 costs 120 (+20%)")
	GameState.level = 3
	assert_true(GameState.level_cost() == 144, "level 3 → 4 costs 144")


func test_level_up_pays_ashes_and_adds_a_point() -> void:
	GameState.ashes = 150
	assert_true(GameState.try_level_up("strength"), "150 ashes buys a level")
	assert_true(GameState.ashes == 50, "paid 100")
	assert_true(GameState.level == 2, "now level 2")
	assert_true(GameState.attributes.strength == 1, "one point in strength")


func test_level_up_refused_when_too_poor() -> void:
	GameState.ashes = 99
	assert_true(not GameState.try_level_up("luck"), "99 < 100: refused")
	assert_true(GameState.ashes == 99 and GameState.level == 1 and GameState.attributes.luck == 0, "nothing changed")


# ---------- Attributes on the player ----------

func test_strength_raises_attack_damage_not_skills() -> void:
	var p := _new_player()
	var light := p.light_damage
	var skill := p.skill_damage
	GameState.attributes.strength = 2
	assert_near(p.light_damage, light * 1.1, 0.001, "+2 strength = +10% light damage")
	assert_near(p.skill_damage, skill, 0.001, "strength doesn't touch skills")


func test_intelligence_raises_skill_damage_and_max_focus() -> void:
	GameState.attributes.intelligence = 2
	var p := _new_player()
	assert_near(p.skill_damage, p.weapon().skill_damage * 1.12, 0.001, "+2 int = +12% skill damage")
	assert_near(p.focus.max_focus, 110.0, 0.001, "+2 int = +10 max Focus")


func test_endurance_raises_health_and_stamina() -> void:
	GameState.attributes.endurance = 3
	var p := _new_player()
	assert_near(p.health.max_health, 124.0, 0.001, "+3 end = +24 health")
	assert_near(p.health.current, 124.0, 0.001, "and starts full")
	assert_near(p.stamina.max_stamina, 118.0, 0.001, "+3 end = +18 stamina")


func test_apply_attributes_after_level_up() -> void:
	var p := _new_player()
	GameState.ashes = 100
	GameState.try_level_up("endurance")
	p.apply_attributes()
	assert_near(p.health.max_health, 108.0, 0.001, "level-up shows straight away")


# ---------- Dropped Ashes ----------

func test_death_drops_all_ashes() -> void:
	GameState.ashes = 75
	GameState.drop_ashes("res://x.tscn", Vector2(10, 20))
	assert_true(GameState.ashes == 0, "carried ashes gone")
	assert_true(GameState.dropped.amount == 75, "pile holds them")


func test_recover_gives_them_back() -> void:
	GameState.ashes = 75
	GameState.drop_ashes("res://x.tscn", Vector2.ZERO)
	GameState.add_ashes(5)
	GameState.recover_ashes()
	assert_true(GameState.ashes == 80, "75 back on top of the 5 earned since")
	assert_true(GameState.dropped.is_empty(), "pile gone")


func test_second_death_loses_the_first_pile() -> void:
	GameState.ashes = 75
	GameState.drop_ashes("res://x.tscn", Vector2.ZERO)
	GameState.ashes = 10
	GameState.drop_ashes("res://x.tscn", Vector2(50, 0))
	assert_true(GameState.dropped.amount == 10, "only the newest pile remains")


func test_dying_with_nothing_leaves_no_pile() -> void:
	GameState.ashes = 75
	GameState.drop_ashes("res://x.tscn", Vector2.ZERO)
	GameState.drop_ashes("res://x.tscn", Vector2.ZERO)  # died again before picking up, carrying 0
	assert_true(GameState.dropped.is_empty(), "the old pile is lost, and there's no empty new one")


# ---------- Save / load ----------

func test_save_and_load_round_trip() -> void:
	GameState.ashes = 42
	GameState.level = 4
	GameState.attributes.luck = 3
	GameState.shards = 2
	GameState.rare_shards = 1
	GameState.weapon_levels = {"res://data/weapons/lance.tres": 3}
	GameState.held_weapon = "res://data/weapons/daggers.tres"
	GameState.shrine_id = "arena_start"
	GameState.drop_ashes("res://x.tscn", Vector2(12, 0))
	GameState.ashes = 7
	GameState.save()
	GameState.reset()
	assert_true(GameState.load_game(), "loads")
	assert_true(GameState.ashes == 7 and typeof(GameState.ashes) == TYPE_INT, "ashes (as a whole number)")
	assert_true(GameState.level == 4 and GameState.attributes.luck == 3, "level and attributes")
	assert_true(GameState.shards == 2 and GameState.rare_shards == 1, "shards")
	assert_true(GameState.weapon_levels.get("res://data/weapons/lance.tres") == 3, "weapon levels")
	assert_true(GameState.held_weapon == "res://data/weapons/daggers.tres" and GameState.shrine_id == "arena_start", "weapon in hand and shrine")
	assert_true(GameState.dropped.amount == 42 and GameState.dropped.x == 12.0, "dropped pile")


func test_no_save_file_keeps_fresh_game() -> void:
	assert_true(not GameState.load_game(), "nothing to load")
	assert_true(GameState.level == 1 and GameState.ashes == 0, "fresh game")


func test_broken_save_file_is_ignored() -> void:
	GameState.ashes = 9
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	assert_true(not GameState.load_game(), "refuses a broken file")
	assert_true(GameState.ashes == 9, "progress in memory untouched")


func test_save_with_wrong_shapes_loads_safely() -> void:
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"ashes": "lots", "level": 3, "attributes": [], "weapon_levels": 5,
		"dropped": {"scene": "res://x.tscn"},  # no amount / position
	}))
	f.close()
	assert_true(GameState.load_game(), "loads what it can")
	assert_true(GameState.ashes == 0, "bad number → 0")
	assert_true(GameState.level == 3, "good values kept")
	assert_true(GameState.attributes.strength == 0, "bad attributes → 0")
	assert_true(GameState.weapon_levels.is_empty(), "bad weapon levels → none")
	assert_true(GameState.dropped.is_empty(), "incomplete pile → no pile")
