extends TestCase
## M6: the loop in the real Arena — shrine rest, respawn point, dying drops Ashes,
## picking them up, and the shrine menu (level up, weapon upgrades).
## (Levels only reload themselves when they are the running scene, so tests
## "reload" by building a fresh Arena.)

const ARENA := "res://scenes/levels/arena.tscn"

var arena: Level


func before_each() -> void:
	await _load_arena()


func after_each() -> void:
	Input.action_release("interact")
	Input.action_release("jump")
	tree.paused = false
	if is_instance_valid(arena):
		arena.queue_free()
	await step(1)


func _load_arena() -> void:
	if is_instance_valid(arena):
		arena.queue_free()
		await step(1)
	GameState.set_flag("intro_seen")  # these tests aren't about the intro
	arena = load(ARENA).instantiate()
	tree.root.add_child(arena)
	await step(3)


func _shrine() -> Shrine:
	return arena.get_node("Shrine")


func _menu() -> ShrineMenu:
	for c in arena.get_children():
		if c is ShrineMenu:
			return c
	return null


func _kill_player() -> void:
	arena.player.hurtbox.receive_hit(make_hit(arena, 100000.0, arena.player.global_position + Vector2(10, -20)))


# ---------- Shrine ----------

func test_fresh_game_starts_at_level_start() -> void:
	assert_near(arena.player.global_position.x, -560.0, 1.0, "no shrine yet: normal start")
	assert_true(_menu() == null, "no menu")


func test_prompt_shows_only_near_the_shrine() -> void:
	var prompt: Label = _shrine().get_node("Prompt")
	assert_true(not prompt.visible, "far away: hidden")
	arena.player.global_position = _shrine().global_position
	await step(3)
	assert_true(prompt.visible, "standing at it: shown")


func test_interact_at_shrine_rests_and_saves() -> void:
	arena.player.global_position = _shrine().global_position
	await step(3)
	Input.action_press("interact")
	await step(2)
	assert_true(GameState.resting, "resting")
	assert_true(GameState.shrine_id == "arena_start", "shrine is the respawn point")
	assert_true(FileAccess.file_exists(GameState.save_path), "game saved")


func test_interact_away_from_shrine_does_nothing() -> void:
	Input.action_press("interact")
	await step(2)
	assert_true(not GameState.resting and GameState.shrine_id == "", "too far: no rest")


func test_after_rest_you_wake_at_the_shrine_with_menu_open() -> void:
	arena.player.global_position = _shrine().global_position
	await step(2)
	_shrine().rest()
	await _load_arena()  # what the reload does in the real game
	assert_near(arena.player.global_position.x, _shrine().global_position.x, 1.0, "spawned at the shrine")
	assert_near(arena.player.focus.current, arena.player.focus.max_focus, 0.001, "Focus refilled")
	assert_true(_menu() != null and tree.paused, "menu open, game paused")
	assert_true(not GameState.resting, "rest flag used up")
	_menu().close()
	await step(2)
	assert_true(not tree.paused, "leaving unpauses")


func test_dying_later_respawns_at_the_shrine_without_menu() -> void:
	GameState.shrine_id = "arena_start"
	await _load_arena()
	assert_near(arena.player.global_position.x, _shrine().global_position.x, 1.0, "respawn point = shrine")
	assert_true(_menu() == null, "no menu when you didn't rest")


# ---------- Dying and the Ash pile ----------

func test_dying_drops_ashes_where_you_fell_and_saves() -> void:
	GameState.ashes = 50
	arena.player.global_position = Vector2(-300, 0)
	await step(2)
	_kill_player()
	assert_true(GameState.ashes == 0, "carried ashes dropped")
	assert_true(GameState.dropped.amount == 50, "pile holds 50")
	assert_near(GameState.dropped.x, -300.0, 2.0, "where you fell")
	assert_true(FileAccess.file_exists(GameState.save_path), "saved, so quitting doesn't dodge the penalty")


func test_walk_into_pile_to_recover() -> void:
	GameState.ashes = 50
	GameState.drop_ashes(ARENA, Vector2(-450, 0))
	await _load_arena()
	var piles := arena.get_children().filter(func(c): return c is AshPile)
	assert_true(piles.size() == 1, "pile waiting in the level")
	arena.player.global_position = Vector2(-450, 0)
	await step(4)
	assert_true(GameState.ashes == 50, "ashes back")
	assert_true(GameState.dropped.is_empty(), "pile used up")
	assert_true(not is_instance_valid(piles[0]), "pile gone")


func test_pile_from_another_level_is_not_shown_here() -> void:
	GameState.ashes = 50
	GameState.drop_ashes("res://somewhere_else.tscn", Vector2(-450, 0))
	await _load_arena()
	var piles := arena.get_children().filter(func(c): return c is AshPile)
	assert_true(piles.is_empty(), "other level's pile stays there")


# ---------- Shrine menu ----------

func _open_menu() -> ShrineMenu:
	var m := ShrineMenu.open(arena, arena.player)
	await step(1)
	return m


func test_menu_level_up_refused_without_ashes() -> void:
	var m := await _open_menu()
	assert_true(not m.level_up("strength"), "0 ashes: refused")
	assert_true(GameState.level == 1, "still level 1")


func test_menu_level_up_applies_at_once() -> void:
	GameState.ashes = 100
	var m := await _open_menu()
	assert_true(m.level_up("endurance"), "levelled")
	assert_near(arena.player.health.max_health, 108.0, 0.001, "more health right away")
	assert_true(GameState.ashes == 0 and GameState.level == 2, "paid")


func test_menu_weapon_upgrade_and_costs_shown() -> void:
	GameState.shards = 1
	var m := await _open_menu()
	m.show_weapons()
	assert_true(m.button_texts()[0] == "Lance +0 -> +1   1 shard", "cost shown: " + m.button_texts()[0])
	var lance: Weapon = arena.player.arsenal.weapons[0]
	assert_true(m.upgrade(lance), "upgraded")
	assert_true(m.button_texts()[0] == "Lance +1 -> +2   2 shards", "page refreshed: " + m.button_texts()[0])
	assert_true(not m.upgrade(lance), "no shards left: refused")


func test_menu_shows_rare_cost_and_max() -> void:
	var lance: Weapon = arena.player.arsenal.weapons[0]
	GameState.weapon_levels[lance.resource_path] = 3
	GameState.weapon_levels["res://data/weapons/greatsword.tres"] = 5
	var m := await _open_menu()
	m.show_weapons()
	assert_true(m.button_texts()[0] == "Lance +3 -> +4   1 rare shard", "rare cost: " + m.button_texts()[0])
	assert_true(m.button_texts()[1] == "Greatsword +5   MAX", "max: " + m.button_texts()[1])


func test_menu_close_saves() -> void:
	GameState.ashes = 100
	var m := await _open_menu()
	m.level_up("luck")
	m.close()
	GameState.reset()
	GameState.load_game()
	assert_true(GameState.attributes.luck == 1, "level-up was saved")


func test_menu_stays_paused_until_the_button_is_let_go() -> void:
	var m := await _open_menu()
	Input.action_press("jump")  # e.g. Space / pad A used to pick "Leave"
	m.close()
	await step(3)
	assert_true(tree.paused, "still paused while the button is held")
	Input.action_release("jump")
	await step(3)
	assert_true(not tree.paused, "unpaused once released")
	assert_true(arena.player.velocity.y >= 0.0, "the knight didn't jump")


func test_dead_body_cannot_pick_up_the_old_pile() -> void:
	GameState.ashes = 40
	GameState.drop_ashes(ARENA, Vector2(-450, 0))
	await _load_arena()
	GameState.ashes = 300
	arena.player.global_position = Vector2(-450, -60)  # dies in the air above the old pile
	await step(1)
	_kill_player()
	await step(40)  # the body falls onto the pile
	assert_true(GameState.dropped.get("amount", 0) == 300, "the new pile holds the 300")
	assert_true(GameState.ashes == 0, "the old 40 stay lost, nothing carried")


func test_picked_up_drops_are_saved_at_once() -> void:
	var e: Enemy = arena.get_node("Skeleton")
	var spot := e.global_position
	e.hurtbox.receive_hit(make_hit(arena, 100000.0, spot + Vector2(-10, -20)))
	await step(30)  # the drop lands
	arena.player.global_position = spot
	await step(3)  # walk into it
	assert_true(drops(arena).ashes == 0, "picked up")
	GameState.reset()
	GameState.load_game()
	assert_true(GameState.ashes == 30, "ashes from the pickup were saved")


func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await step(2)


func test_menu_pad_b_goes_back_then_leaves() -> void:
	var m := await _open_menu()
	m.show_level_up()
	await _pad(JOY_BUTTON_B)
	assert_true(m.button_texts()[0].begins_with("Level up"), "B: back to the main page")
	await _pad(JOY_BUTTON_B)
	await step(2)
	assert_true(not tree.paused, "B on the main page leaves the menu")


func test_menu_pad_a_presses_the_selected_button() -> void:
	GameState.ashes = 100
	var m := await _open_menu()
	await _pad(JOY_BUTTON_A)  # first button = Level up
	assert_true(m.button_texts()[0].begins_with("Strength"), "A opened the level-up page")


func test_resting_refills_potions() -> void:
	GameState.use_potion("health")
	GameState.use_potion("mana")
	arena.player.global_position = _shrine().global_position
	await step(2)
	_shrine().rest()
	await _load_arena()
	assert_true(GameState.potions.health == 1 and GameState.potions.mana == 1, "both refilled")
	_menu().close()
	await step(2)


func test_dying_refills_potions_and_saves_them() -> void:
	GameState.use_potion("health")
	_kill_player()
	await step(2)
	GameState.reset()
	GameState.potions.health = 0  # (reset gives full ones; prove the save had them full)
	GameState.load_game()
	assert_true(GameState.potions.health == 1, "you wake with full potions")
