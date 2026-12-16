extends TestCase
## Health and mana potions: drinking, refilling, sapphire upgrades, saving, HUD, shrine menu.
## Floor top is y = 0. Player stands at x = -200.

var world: Node2D
var player: Player
var hud: Hud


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
	hud = load("res://scenes/ui/hud.tscn").instantiate()
	world.add_child(hud)
	tree.root.add_child(world)
	await step(3)
	hud.bind(player)
	await step(2)


func after_each() -> void:
	for a in ["drink", "swap_potion", "move_right"]:
		Input.action_release(a)
	world.queue_free()
	await step(1)


func _tap(action: String) -> void:
	Input.action_press(action)
	await step(2)
	Input.action_release(action)


func _hurt_player(amount: float) -> void:
	player.health.take_damage(amount)


# ---------- GameState ----------

func test_start_with_one_of_each() -> void:
	for k in GameState.POTIONS:
		assert_true(GameState.potions[k] == 1 and GameState.potion_max[k] == 1, "%s: 1/1" % k)
	assert_true(GameState.selected_potion == "health", "health selected first")


func test_use_until_empty_then_refill() -> void:
	assert_true(GameState.use_potion("health"), "drank one")
	assert_true(not GameState.use_potion("health"), "none left: refused")
	assert_true(GameState.potions.health == 0 and GameState.potions.mana == 1, "only health used")
	GameState.refill_potions()
	assert_true(GameState.potions.health == 1, "refilled")


func test_sapphire_upgrade_costs_one_and_gives_a_full_potion() -> void:
	assert_true(not GameState.try_upgrade_potion("health"), "no red sapphire: refused")
	GameState.sapphires.health = 1
	GameState.potions.health = 0
	assert_true(GameState.try_upgrade_potion("health"), "upgraded")
	assert_true(GameState.potion_max.health == 2 and GameState.potions.health == 1, "2 max, the new one is full")
	assert_true(GameState.sapphires.health == 0, "paid")
	assert_true(GameState.potion_max.mana == 1, "mana untouched (needs blue)")


func test_upgrades_stop_at_the_max() -> void:
	GameState.sapphires.mana = 99
	for i in 10:
		GameState.try_upgrade_potion("mana")
	assert_true(GameState.potion_max.mana == GameState.balance.potion_max_count, "capped at %d" % GameState.balance.potion_max_count)
	assert_true(GameState.sapphires.mana == 99 - (GameState.balance.potion_max_count - 1), "only paid for real upgrades")


func test_potions_are_saved() -> void:
	GameState.sapphires = {"health": 2, "mana": 1}
	GameState.try_upgrade_potion("health")
	GameState.use_potion("mana")
	GameState.swap_potion()
	GameState.save()
	GameState.reset()
	GameState.load_game()
	assert_true(GameState.potion_max.health == 2 and GameState.potions.health == 2, "health 2/2")
	assert_true(GameState.potions.mana == 0, "mana used")
	assert_true(GameState.sapphires.health == 1 and GameState.sapphires.mana == 1, "sapphires kept")
	assert_true(GameState.selected_potion == "mana", "selection kept")


func test_old_or_broken_save_gets_safe_potions() -> void:
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string('{"ashes": 5, "potion_max": {"health": 99, "mana": -3}, "potions": {"health": 50}, "sapphires": {"mana": -2}, "selected_potion": 7}')
	f.close()
	GameState.load_game()
	assert_true(GameState.potion_max.health == GameState.balance.potion_max_count, "too many: capped")
	assert_true(GameState.potion_max.mana == 1, "too few: back to the start count")
	assert_true(GameState.potions.health == GameState.potion_max.health, "can't hold more than max")
	assert_true(GameState.potions.mana == 1, "missing: full")
	assert_true(GameState.sapphires.mana == 0 and GameState.sapphires.health == 0, "no negative sapphires")
	assert_true(GameState.selected_potion == "health", "bad selection: health")


# ---------- Drinking ----------

func test_drinking_heals_half_after_a_short_drink() -> void:
	_hurt_player(80.0)
	await _tap("drink")
	await step(5)
	assert_true(player.machine.is_in(&"Drink"), "drinking")
	assert_true(GameState.potions.health == 0, "potion used at once")
	assert_near(player.health.current, 20.0, 0.01, "no heal yet")
	await step(roundi(player.drink_time * 60.0))
	assert_near(player.health.current, 20.0 + player.health.max_health * 0.5, 0.01, "healed half")
	assert_true(player.machine.is_in(&"Move"), "back to normal")


func test_mana_potion_refills_focus() -> void:
	GameState.swap_potion()
	player.focus.try_spend(player.focus.current)
	await _tap("drink")
	await step(roundi(player.drink_time * 60.0) + 5)
	assert_near(player.focus.current, player.focus.max_focus * 0.5, 0.01, "half the Focus bar")
	assert_true(GameState.potions.mana == 0 and GameState.potions.health == 1, "a mana potion used")


func test_drinking_plays_the_drink_animation() -> void:
	_hurt_player(50.0)  # full health refuses the potion
	await _tap("drink")
	await step(2)
	assert_true(player.sprite.animation == &"drink", "flask to the visor")


func test_hit_while_drinking_wastes_the_potion() -> void:
	_hurt_player(50.0)
	await _tap("drink")
	await step(5)
	player.hurtbox.receive_hit(make_hit(world, 10.0, player.global_position + Vector2(10, -20)))
	await step(roundi(player.drink_time * 60.0) + 5)
	assert_near(player.health.current, 40.0, 0.01, "no heal, only the hit")
	assert_true(GameState.potions.health == 0, "potion gone")


func test_drinking_walks_slowly() -> void:
	_hurt_player(50.0)
	await _tap("drink")
	Input.action_press("move_right")
	await step(20)
	assert_true(player.machine.is_in(&"Drink"), "still drinking")
	assert_near(player.velocity.x, player.drink_walk_speed, 0.01, "slow walk")


func test_no_potion_left_refuses_and_flashes() -> void:
	GameState.potions.health = 0
	_hurt_player(50.0)
	var refused := [false]
	player.potion_refused.connect(func(): refused[0] = true)
	await _tap("drink")
	await step(2)
	assert_true(not player.machine.is_in(&"Drink"), "no drinking from an empty bottle")
	assert_true(refused[0], "told the HUD")


func test_swap_button_switches_the_potion() -> void:
	await _tap("swap_potion")
	await step(2)
	assert_true(GameState.selected_potion == "mana", "mana selected")
	await _tap("swap_potion")
	await step(2)
	assert_true(GameState.selected_potion == "health", "back to health")


# ---------- HUD ----------

func test_hud_shows_counts_and_selection() -> void:
	GameState.sapphires.health = 1
	GameState.try_upgrade_potion("health")
	GameState.use_potion("mana")
	assert_true(hud.potion_labels.health.text == "2/2", "health: " + hud.potion_labels.health.text)
	assert_true(hud.potion_labels.mana.text == "0/1", "mana: " + hud.potion_labels.mana.text)
	assert_true(hud.potion_icons.health.selected and not hud.potion_icons.mana.selected, "health marked")
	assert_true(hud.potion_icons.mana.empty, "empty mana flask goes dark")
	GameState.swap_potion()
	assert_true(hud.potion_icons.mana.selected, "swap moves the mark")


# ---------- Shrine menu ----------

func test_shrine_menu_upgrades_potions() -> void:
	GameState.sapphires.mana = 1
	var m := ShrineMenu.open(world, player)
	await step(1)
	assert_true("Upgrade potions" in m.button_texts(), "on the main page")
	m.show_potions()
	assert_true(m.button_texts()[1] == "Mana potions  1 -> 2   1 blue sapphire", "cost shown: " + m.button_texts()[1])
	assert_true(not m.upgrade_potion("health"), "no red: refused")
	assert_true(m.upgrade_potion("mana"), "blue spent")
	assert_true(GameState.potion_max.mana == 2, "2 mana potions")
	m.close()
	tree.paused = false


func test_drinking_is_saved_at_once() -> void:
	_hurt_player(50.0)
	await _tap("drink")
	await step(3)
	GameState.reset()
	GameState.load_game()
	assert_true(GameState.potions.health == 0, "quitting now won't give it back")


func test_a_cutscene_stopping_the_drink_gives_the_potion_back() -> void:
	_hurt_player(50.0)
	await _tap("drink")
	await step(5)
	player.machine.change_to(&"Scripted")
	assert_true(GameState.potions.health == 1, "potion back in the bag")
	player.machine.change_to(&"Move")


func test_full_bar_refuses_the_drink() -> void:
	var refused := [false]
	player.potion_refused.connect(func(): refused[0] = true)
	await _tap("drink")  # full health
	await step(2)
	assert_true(not player.machine.is_in(&"Drink") and refused[0], "refused at full health")
	assert_true(GameState.potions.health == 1, "not wasted")


func test_luck_adds_only_a_little_sapphire_chance() -> void:
	GameState.attributes.luck = 10
	assert_near(GameState.sapphire_chance_bonus(), 0.05, 0.0001, "10 luck: +5 points of %")
