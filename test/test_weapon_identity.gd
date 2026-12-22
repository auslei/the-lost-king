extends TestCase
## Acceptance tests for docs/plans/weapon-identity-20261222.md: hit-stop, an attack set
## per weapon type, the guarded walk, weapons found in the world, old saves.
## Combat world: floor top is y = 0, player at x = -200 facing right.

const ACTIONS := ["attack_light", "attack_heavy", "switch_weapon", "block", "move_right", "weapon_skill"]
const CEMETERY := "res://scenes/levels/cemetery.tscn"
const LANCE := "res://data/weapons/lance.tres"
const GREATSWORD := "res://data/weapons/greatsword.tres"
const DAGGERS := "res://data/weapons/daggers.tres"
const SCYTHE := "res://data/weapons/hellfang_scythe.tres"

var world: Node2D
var player: Player
var level: Level


func before_each() -> void:
	world = Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(800, 32)
	shape.shape = rect
	shape.position = Vector2(0, 16)
	floor_body.add_child(shape)
	world.add_child(floor_body)
	tree.root.add_child(world)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	if is_instance_valid(world):
		world.queue_free()
	if is_instance_valid(level):
		level.queue_free()
	level = null
	await step(1)


## A knight who has found `found` (weapon file paths) on top of the starting Lance.
func _spawn_player(found: Array[String] = []) -> void:
	GameState.found_weapons = found
	player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(-200, 0)
	world.add_child(player)
	await step(5)


func _press(action: String) -> void:
	Input.action_press(action)
	await step(2)
	Input.action_release(action)


func _dummy_at(x: float) -> TrainingDummy:
	var dummy: TrainingDummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(x, 0)
	world.add_child(dummy)
	return dummy


func _hold(path: String) -> void:
	GameState.held_weapon = path
	player.arsenal.changed.emit()
	await step(1)


func _wait_for_move() -> void:
	for i in 300:
		if player.machine.is_in(&"Move"):
			return
		await step(1)


## Presses `action` and returns the attack animation it plays.
func _attack_anim(action: String) -> StringName:
	player.stamina.current = player.stamina.max_stamina
	await _press(action)
	await step(1)
	var anim := player.sprite.animation
	await _wait_for_move()
	return anim


# ---------- 1. Hit-stop ----------

## Swings at a dummy and counts the drawn frames during which the game stood still.
func _frozen_frames(action: String) -> int:
	_dummy_at(-170)
	Input.action_press(action)
	var frozen := 0
	for i in 150:
		await tree.process_frame
		if i == 3:
			Input.action_release(action)
		if Engine.time_scale < 1.0:
			frozen += 1
	return frozen


func test_a_landed_hit_freezes_the_game_briefly() -> void:
	await _spawn_player()
	var light := await _frozen_frames("attack_light")
	assert_true(light >= 2 and light <= 12, "a light hit freezes for a few frames (%d)" % light)
	assert_near(Engine.time_scale, 1.0, 0.001, "and time runs again afterwards")


func test_a_heavy_hit_freezes_longer_than_a_light() -> void:
	await _spawn_player()
	var light := await _frozen_frames("attack_light")
	var heavy := await _frozen_frames("attack_heavy")
	assert_true(heavy > light, "heavy freezes longer (%d) than light (%d)" % [heavy, light])


func test_hit_stop_set_to_zero_never_freezes() -> void:
	await _spawn_player()
	player.hit_stop_light = 0.0
	player.hit_stop_heavy = 0.0
	assert_true(await _frozen_frames("attack_light") == 0, "no freeze on a light hit")
	assert_true(await _frozen_frames("attack_heavy") == 0, "no freeze on a heavy hit")


# ---------- 2. Attack sets per weapon type ----------

func test_each_weapon_type_has_its_own_light_attack() -> void:
	await _spawn_player([GREATSWORD, DAGGERS])
	var seen := {}
	for path in [LANCE, GREATSWORD, DAGGERS]:
		await _hold(path)
		seen[await _attack_anim("attack_light")] = true
	assert_true(seen.size() == 3, "three different light animations (%s)" % [seen.keys()])


func test_daggers_and_lance_have_different_heavies() -> void:
	await _spawn_player([GREATSWORD, DAGGERS])
	await _hold(LANCE)
	var lance := await _attack_anim("attack_heavy")
	await _hold(DAGGERS)
	var daggers := await _attack_anim("attack_heavy")
	assert_true(lance != daggers, "lance %s vs daggers %s" % [lance, daggers])


func test_scythe_uses_the_greatsword_set() -> void:
	await _spawn_player([GREATSWORD, SCYTHE])
	await _hold(GREATSWORD)
	var light := await _attack_anim("attack_light")
	var heavy := await _attack_anim("attack_heavy")
	await _hold(SCYTHE)
	assert_true(await _attack_anim("attack_light") == light, "same light set")
	assert_true(await _attack_anim("attack_heavy") == heavy, "same heavy set")


func test_every_weapon_type_still_hits_with_light_and_heavy() -> void:
	await _spawn_player([GREATSWORD, DAGGERS])
	for path in [LANCE, GREATSWORD, DAGGERS]:
		await _hold(path)
		var dummy := _dummy_at(-200 + player.weapon().reach - 6.0)
		await step(2)
		await _attack_anim("attack_light")
		assert_near(dummy.health.max_health - dummy.health.current, player.light_damage, 0.001,
			"%s light lands once" % player.weapon().display_name)
		dummy.health.restore_full()
		await step(40)  # past the combo window
		await _attack_anim("attack_heavy")
		assert_near(dummy.health.max_health - dummy.health.current, player.heavy_damage, 0.001,
			"%s heavy lands once" % player.weapon().display_name)
		dummy.queue_free()
		await step(40)


# ---------- 3. Guarded walk ----------

func test_walking_with_the_shield_up_plays_block_walk() -> void:
	await _spawn_player()
	Input.action_press("block")
	await step(6)
	assert_true(player.sprite.animation == &"block", "standing guard: block pose (%s)" % player.sprite.animation)
	Input.action_press("move_right")
	await step(12)
	assert_true(player.sprite.animation == &"block_walk", "walking: block_walk (%s)" % player.sprite.animation)
	assert_true(player.sprite.is_playing(), "and it is animating")
	Input.action_release("move_right")
	await step(20)
	assert_true(player.sprite.animation == &"block", "stopped: back to the guard pose (%s)" % player.sprite.animation)


# ---------- 4. Finding weapons ----------

func _names() -> Array:
	return player.arsenal.weapons.map(func(w): return w.display_name)


func test_new_game_starts_with_only_the_lance() -> void:
	await _spawn_player()
	assert_true(_names() == ["Lance"], "a new knight carries only the Lance (%s)" % [_names()])


func test_switching_with_one_weapon_does_nothing() -> void:
	await _spawn_player()
	await _press("switch_weapon")
	await step(2)
	assert_true(player.weapon().display_name == "Lance", "still the Lance")
	assert_true(player.machine.is_in(&"Move"), "and still free to move")


func _load_cemetery() -> void:
	world.queue_free()
	GameState.set_flag("intro_seen")
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(4)
	player = level.player


func _weapon_treasure(path: String) -> Treasure:
	for t in level.get_children():
		if t is Treasure and t.get("weapon") != null and t.weapon.resource_path == path:
			return t
	return null


## The chest in the Cemetery that holds this weapon (since the vertical world, weapons are in chests).
func _weapon_chest(path: String) -> Chest:
	for child in level.get_children():
		if child is Chest and child.weapon and child.weapon.resource_path == path:
			return child
	return null


func test_cemetery_holds_the_greatsword_and_the_daggers() -> void:
	await _load_cemetery()
	assert_true(_weapon_chest(GREATSWORD) != null, "a chest holds the greatsword")
	assert_true(_weapon_chest(DAGGERS) != null, "a chest holds the daggers")


func test_opening_the_greatsword_chest_adds_it_shows_a_banner_and_stays_after_reload() -> void:
	await _load_cemetery()
	var chest := _weapon_chest(GREATSWORD)
	assert_true(chest != null and not chest.opened, "the greatsword chest is closed")
	if chest == null:
		return
	for e in level.get_children():
		if e is Enemy:
			e.queue_free()  # nobody gets in the way
	player.global_position = chest.global_position
	await step(20)
	Input.action_press("interact")
	await step(3)
	Input.action_release("interact")
	await step(4)
	assert_true(chest.opened, "interact opens it")
	assert_true("Greatsword" in _names(), "the greatsword is carried now (%s)" % [_names()])
	assert_true(level.hud.banner.visible and "Greatsword" in level.hud.banner.text,
		"a banner names it ('%s')" % level.hud.banner.text)
	# Reload: a fresh level, read from the save file.
	level.queue_free()
	await step(2)
	GameState.reset()
	assert_true(GameState.load_game(), "opening the chest saved the game")
	GameState.shrine_id = ""
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(4)
	player = level.player
	assert_true("Greatsword" in _names(), "still carried after a reload")
	assert_true(_weapon_chest(GREATSWORD).opened, "and its chest is open and empty")


# ---------- 5. Old saves ----------

func test_a_save_from_before_keeps_all_three_weapons() -> void:
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"ashes": 50, "found_weapons": []}))  # no "version": an old save
	f.close()
	assert_true(GameState.load_game(), "old save loads")
	await _spawn_player(GameState.found_weapons)
	assert_true(_names() == ["Lance", "Greatsword", "Twin Daggers"], "old saves keep their weapons (%s)" % [_names()])


func test_a_new_save_does_not_get_free_weapons() -> void:
	GameState.save()
	GameState.reset()
	assert_true(GameState.load_game(), "new save loads")
	assert_true(GameState.found_weapons.is_empty(), "nothing found yet stays nothing found")


# ---------- Section tests (review fixes) ----------

func test_a_thrown_knife_also_freezes_the_game_when_it_lands() -> void:
	await _spawn_player([DAGGERS])
	await _hold(DAGGERS)
	_dummy_at(-120)
	player.focus.gain(100.0)
	Input.action_press("weapon_skill")
	var frozen := 0
	for i in 90:
		await tree.process_frame
		if i == 3:
			Input.action_release("weapon_skill")
		if Engine.time_scale < 1.0:
			frozen += 1
	assert_true(frozen >= 2, "the knife's hit freezes the game (%d frames)" % frozen)


func test_the_greatsword_slash_has_a_taller_hit_zone_than_the_lance() -> void:
	await _spawn_player([GREATSWORD])
	var lance: float = player.hitbox_shape().shape.size.y
	await _hold(GREATSWORD)
	assert_true(player.hitbox_shape().shape.size.y > lance, "taller zone for the wide slash")


func test_old_save_with_the_scythe_keeps_the_old_switch_order() -> void:
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"found_weapons": [SCYTHE]}))
	f.close()
	GameState.load_game()
	assert_true(GameState.found_weapons == [GREATSWORD, DAGGERS, SCYTHE], "greatsword, daggers, then the scythe (%s)" % [GameState.found_weapons])


func test_a_held_weapon_you_do_not_carry_is_forgotten() -> void:
	GameState.held_weapon = GREATSWORD
	await _spawn_player()
	assert_true(player.weapon().display_name == "Lance", "the Lance is in hand")
	GameState.find_weapon(GREATSWORD)
	assert_true(player.weapon().display_name == "Lance", "finding the greatsword does not swap it in")


func test_weapon_treasure_over_a_pit_gives_the_weapon_and_no_shards() -> void:
	await _spawn_player()
	var t: Treasure = load("res://scenes/world/treasure.tscn").instantiate()
	t.once_id = "pit_sword"
	t.weapon = load(GREATSWORD)
	t.position = Vector2(2000, 0)  # far past the floor's end: nothing below
	world.add_child(t)
	await step(4)
	assert_true(GREATSWORD in GameState.found_weapons, "the weapon is handed over")
	assert_true(GameState.shards == 0, "and no free shard")


func test_two_banners_in_a_row_keep_the_second_one_up() -> void:
	var hud: Hud = load("res://scenes/ui/hud.tscn").instantiate()
	hud.banner_time = 0.3
	world.add_child(hud)
	hud.show_banner("first")
	await step(40)  # the first banner is fading out now
	hud.show_banner("second")
	await step(15)
	assert_true(hud.banner.visible and hud.banner.modulate.a > 0.9, "the second banner is still fully shown")
	hud.queue_free()


func test_guarding_against_a_wall_does_not_walk_on_the_spot() -> void:
	await _spawn_player()
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 200)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(-170, -100)
	world.add_child(wall)
	Input.action_press("block")
	Input.action_press("move_right")
	await step(90)  # walks up to the wall and keeps pushing
	assert_true(player.sprite.animation == &"block", "pushing a wall: guard pose, no shuffle (%s)" % player.sprite.animation)
