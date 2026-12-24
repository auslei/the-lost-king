extends TestCase
## Player attacks against a training dummy, and the player getting hit.
## Floor top is y = 0. Player stands at x = -200 facing right.

const ACTIONS := ["move_left", "move_right", "jump", "attack_light", "attack_heavy", "switch_weapon"]

var world: Node2D
var player: Player
var dummy: TrainingDummy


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


func _add_dummy(x: float, attacks := false) -> void:
	dummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(x, 0)
	dummy.attacks = attacks
	world.add_child(dummy)
	await step(2)


## Tap a button. Waits 2 steps: `physics_frame` fires just BEFORE nodes run their
## physics code, so the player only sees the press during the second step.
func _press(action: String) -> void:
	Input.action_press(action)
	await step(2)
	Input.action_release(action)


func test_light_attack_hits_dummy_in_reach() -> void:
	await _add_dummy(-170)
	await _press("attack_light")
	assert_true(player.machine.is_in(&"Attack"), "should be attacking")
	assert_near(player.stamina.current, 100.0 - player.light_stamina, 0.5, "light attack spends stamina")
	await step(40)
	assert_near(dummy.health.max_health - dummy.health.current, player.light_damage, 0.001,
		"exactly one light hit should land")
	assert_true(player.machine.is_in(&"Move"), "back to Move after the swing")


func test_attack_misses_dummy_out_of_reach() -> void:
	await _add_dummy(-100)  # 100 px away; the lance reaches about 46 px
	await _press("attack_light")
	await step(40)
	assert_near(dummy.health.current, dummy.health.max_health, 0.001, "out of reach: no damage")


func test_attack_behind_misses() -> void:
	await _add_dummy(-230)  # behind the player, who faces right
	await _press("attack_light")
	await step(40)
	assert_near(dummy.health.current, dummy.health.max_health, 0.001, "lance only hits in front")


func test_heavy_attack_costs_and_deals_more() -> void:
	await _add_dummy(-170)
	await _press("attack_heavy")
	assert_near(player.stamina.current, 100.0 - player.heavy_stamina, 0.5, "heavy spends more stamina")
	await step(70)
	assert_near(dummy.health.max_health - dummy.health.current, player.heavy_damage, 0.001,
		"one heavy hit should land")


## The sword's hit zone as a rectangle in the player's local space (facing right).
func _zone() -> Rect2:
	var shape := player.hitbox_shape()
	var size: Vector2 = shape.shape.size
	return Rect2(shape.position - size / 2.0, size)


func _arcs() -> int:
	var n := 0
	for c in player.body.get_children():
		if c is SlashArc:
			n += 1
	return n


func test_light_swing_hits_a_low_hound() -> void:
	# Hounds are short (18 px). The old chest-high sword zone passed over them.
	var hound: Enemy = load("res://scenes/enemies/hell_hound.tscn").instantiate()
	hound.position = Vector2(-170, 0)
	world.add_child(hound)
	await step(1)
	var hp := hound.health.current
	await _press("attack_light")
	await step(20)
	assert_true(hound.health.current < hp, "a light swing reaches a hound on the ground")


func test_heavy_chop_zone_is_taller_and_longer() -> void:
	var light := _zone()
	assert_near(light.end.x, player.weapon().reach, 0.001, "light zone ends at the weapon's reach")
	assert_true(light.end.y > -18.0, "light zone reaches down to hound height")
	await _press("attack_heavy")
	var heavy := _zone()
	assert_near(heavy.end.x, player.weapon().reach * player.heavy_reach_bonus, 0.001, "heavy reaches further")
	assert_near(heavy.end.y, 0.0, 0.001, "heavy chop reaches the ground")
	assert_near(heavy.position.y, -player.heavy_zone_top, 0.001, "heavy chop starts above the head")
	assert_true(heavy.size.y > light.size.y, "heavy zone is taller than light")
	await step(80)
	assert_true(player.machine.is_in(&"Move"), "swing over")
	assert_near(_zone().end.x, player.weapon().reach, 0.001, "back to the light zone after the chop")


func test_only_heavy_shows_the_slash_arc() -> void:
	await _press("attack_light")
	await step(12)
	assert_true(_arcs() == 0, "light swing: no chop arc")
	await step(40)
	await _press("attack_heavy")
	var seen := false
	for i in 30:
		if _arcs() > 0:
			seen = true
			break
		await step(1)
	assert_true(seen, "heavy chop draws its arc")
	await step(40)
	assert_true(_arcs() == 0, "the arc frees itself")


# ---------- Knockback ----------

func _mob(path: String, x: float) -> Enemy:
	var e: Enemy = load(path).instantiate()
	e.position = Vector2(x, 0)
	world.add_child(e)
	return e


## Hit `e` from its left with a shove of `push` px; returns how far it moved.
func _shove(e: Enemy, push: float) -> float:
	await step(2)
	var x0 := e.global_position.x
	var hit := make_hit(world, 1.0, e.global_position + Vector2(-20, -10))
	hit.knockback = push
	e.hurtbox.receive_hit(hit)
	for i in 30:
		if not e.is_flinching():
			break
		await step(1)
	return e.global_position.x - x0


func test_light_hit_pushes_a_mob_back_a_little() -> void:
	var e := _mob("res://scenes/enemies/skeleton.tscn", 100)
	var moved := await _shove(e, player.light_knockback)
	assert_near(moved, player.light_knockback, 2.0, "light hit: pushed back about %d px" % player.light_knockback)


func test_heavy_hit_pushes_a_mob_further() -> void:
	var e := _mob("res://scenes/enemies/skeleton.tscn", 100)
	var moved := await _shove(e, player.heavy_knockback)
	assert_near(moved, player.heavy_knockback, 2.0, "heavy hit: pushed back further")


func test_heavy_mob_shrugs_off_light_hits() -> void:
	var e := _mob("res://scenes/enemies/hell_beast.tscn", 100)
	assert_true(e.knockback_resistance > player.light_knockback, "Hell Beast is heavier than a light shove")
	var moved := await _shove(e, player.light_knockback)
	assert_near(moved, 0.0, 0.5, "light hit doesn't move it")
	moved = await _shove(e, player.heavy_knockback)
	assert_near(moved, player.heavy_knockback - e.knockback_resistance, 2.0, "heavy hit nudges it a little")


## Hit-stop sets the time step to 0. Dividing by it once made a pushed mob's position "not a
## number": it vanished, and the game slowed to about 1 picture a second.
func test_push_survives_frozen_time() -> void:
	for path in ["res://scenes/enemies/skeleton.tscn", "res://scenes/enemies/fire_skull.tscn"]:
		var e := _mob(path, 100)
		await step(2)
		e.knock_back(1.0, player.light_knockback)
		assert_true(e.is_flinching(), "being pushed: " + path)
		var before := e.global_position
		e._physics_process(0.0)
		assert_true(e.global_position.is_finite() and e.velocity.is_finite(), "still at a real place: " + path)
		assert_true(e.global_position == before, "stands still while time is frozen: " + path)
		assert_true(e.is_flinching(), "the push is not lost: " + path)
		await step(20)
		assert_true(not e.is_flinching() and e.global_position.is_finite(), "the push finishes afterwards: " + path)
		e.free()


func test_boss_never_moves() -> void:
	var e := _mob("res://scenes/bosses/hellcat.tscn", 100)
	await step(2)
	e.knock_back(1.0, player.heavy_knockback)
	assert_true(not e.is_flinching(), "the boss shrugs off even a heavy chop")


func test_push_stops_at_a_ledge() -> void:
	var e := _mob("res://scenes/enemies/skeleton.tscn", 395)  # floor ends at x = 400
	var moved := await _shove(e, player.heavy_knockback)
	assert_true(moved < 6.0, "not shoved off the edge")
	assert_true(e.is_on_floor(), "still standing on the floor")


func test_swings_carry_their_knockback() -> void:
	await _press("attack_light")
	await step(10)
	assert_near(player.hitbox.knockback, player.light_knockback, 0.001, "light swing shoves lightly")
	await step(40)
	await _press("attack_heavy")
	await step(30)
	assert_near(player.hitbox.knockback, player.heavy_knockback, 0.001, "heavy chop shoves harder")


func test_light_is_a_thrust_and_heavy_a_chop() -> void:
	await _press("attack_light")
	assert_true(player.sprite.animation == &"attack_light", "light plays the thrust")
	await step(40)
	await _press("attack_heavy")
	assert_true(player.sprite.animation == &"attack_heavy", "heavy plays the chop")


func test_heavy_hits_only_when_the_chop_comes_down() -> void:
	await _press("attack_heavy")
	var first_active := -1
	for i in 90:
		if player.hitbox.is_active():
			first_active = player.sprite.frame
			break
		await step(1)
	assert_true(first_active == 4, "hitbox comes on with the downswing, frame 4 (got %d)" % first_active)


func test_dying_plays_the_death_animation() -> void:
	player.hurtbox.receive_hit(make_hit(world, 1000.0, Vector2(-150, 0)))
	await step(2)
	assert_true(player.sprite.animation == &"death", "falls back, not just a flinch")


# ---------- The lance (weapon sprite) ----------

func test_lance_shows_only_in_combat_moves() -> void:
	assert_true(not player.weapon_sprite.visible, "idle: no lance in hand")
	await _press("attack_light")
	assert_true(player.weapon_sprite.visible, "thrust: lance in hand")
	await step(40)
	assert_true(not player.weapon_sprite.visible, "back to idle: hidden again")


func test_lance_follows_the_fist_frame_by_frame() -> void:
	await _press("attack_heavy")
	var seen := {}
	for i in 60:
		if player.sprite.animation != &"attack_heavy":
			break
		var pose: Array = Player.HAND[&"attack_heavy"][player.sprite.frame]
		assert_near(player.weapon_sprite.rotation_degrees, pose[1], 0.01, "angle of frame %d" % player.sprite.frame)
		assert_true(player.weapon_sprite.position.is_equal_approx(player.sprite.offset + pose[0]),
			"fist of frame %d" % player.sprite.frame)
		seen[player.sprite.frame] = true
		await step(1)
	assert_true(seen.has(2) and seen.has(5), "raised overhead, then chopped down")


func test_each_weapon_shows_its_own_picture() -> void:
	var seen := {}
	for i in player.arsenal.weapons.size():
		var w := player.weapon()
		assert_true(player.weapon_sprite.texture == w.sprite and w.sprite != null, "%s in hand" % w.display_name)
		assert_true(player.weapon_sprite.offset == -w.grip, "%s held by its grip" % w.display_name)
		seen[w.sprite] = true
		player.arsenal.switch_next()
		await step(1)
	assert_true(seen.size() == player.arsenal.weapons.size(), "every weapon looks different")


func test_no_attack_when_stamina_empty() -> void:
	await _add_dummy(-170)
	player.stamina.try_spend(1000.0)
	await _press("attack_light")
	assert_true(player.machine.is_in(&"Move"), "empty stamina: attack refused")
	await step(30)
	assert_near(dummy.health.current, dummy.health.max_health, 0.001, "no damage")


func test_cannot_run_while_attacking() -> void:
	await _press("attack_light")
	Input.action_press("move_right")
	await step(10)
	assert_true(player.machine.is_in(&"Attack"), "still in the swing")
	assert_true(absf(player.velocity.x) < 1.0, "holding right does not move during a light attack")


func test_attacking_dummy_hurts_player_and_knocks_back() -> void:
	dummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(-170, 0)
	dummy.attacks = true
	dummy.attack_interval = 0.3
	dummy.facing = -1  # facing the player
	world.add_child(dummy)
	await step(25)
	assert_near(player.health.current, 100.0 - dummy.attack_damage, 0.001, "dummy's swing should land once")
	assert_true(player.machine.is_in(&"Hurt"), "player staggers")
	assert_true(player.velocity.x < 0.0, "knocked back away from the dummy (to the left)")


func test_player_dies_at_zero_health() -> void:
	var died := [false]
	player.died.connect(func(): died[0] = true)
	player.health.take_damage(95.0)
	player.hurtbox.receive_hit(make_hit(world, 10.0, Vector2(-150, 0)))
	await step(1)
	assert_true(player.machine.is_in(&"Dead"), "player should be dead")
	assert_true(died[0], "died signal should fire")
	assert_true(not player.hurtbox.receive_hit(make_hit(world, 10.0, Vector2.ZERO)), "the dead can't be hit again")


func test_dead_player_ignores_input() -> void:
	player.hurtbox.receive_hit(make_hit(world, 1000.0, Vector2(-150, 0)))
	var x := player.position.x
	Input.action_press("move_right")
	await step(20)
	assert_near(player.position.x, x, 1.0, "no running when dead")


func test_dummy_health_resets_after_a_pause() -> void:
	await _add_dummy(-170)
	dummy.hurtbox.receive_hit(make_hit(world, 50.0, Vector2.ZERO))
	await step(30)
	assert_true(dummy.health.current < dummy.health.max_health, "still damaged shortly after")
	await step(int(dummy.reset_after * 60))
	assert_near(dummy.health.current, dummy.health.max_health, 0.001, "refills after reset_after seconds")


func test_dummy_colour_recovers_after_rapid_hits() -> void:
	await _add_dummy(-170)
	dummy.hurtbox.receive_hit(make_hit(world, 1.0, Vector2.ZERO))
	await step(2)
	dummy.hurtbox.receive_hit(make_hit(world, 1.0, Vector2.ZERO))  # second hit mid-flash
	await step(20)
	assert_true(dummy.sprite.modulate.is_equal_approx(TrainingDummy.BASE_COLOR), "flash should fade back to normal")


func test_dummy_flash_during_warning_returns_to_normal_after_swing() -> void:
	dummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(100, 0)  # far from the player
	dummy.attacks = true
	dummy.attack_interval = 0.5
	dummy.telegraph_time = 0.3
	world.add_child(dummy)
	await step(20)  # warning showing
	dummy.hurtbox.receive_hit(make_hit(world, 1.0, Vector2.ZERO))
	await step(3)
	assert_true(not dummy.sprite.modulate.is_equal_approx(TrainingDummy.BASE_COLOR), "still flashing/warning")
	await step(15)  # swing has happened
	assert_true(dummy.sprite.modulate.is_equal_approx(TrainingDummy.BASE_COLOR), "normal colour after the swing")


# ---------- Light → heavy combo ----------

func _arc_colors() -> Array:
	var out := []
	for c in player.body.get_children():
		if c is SlashArc:
			out.append(c.color)
	return out


func test_combo_heavy_shows_a_gold_arc() -> void:
	await _press("attack_light")
	await step(6)
	await _press("attack_heavy")
	var gold := false
	for i in 150:
		await step(1)
		for c in _arc_colors():
			gold = gold or c == Color(1.0, 0.85, 0.3)
	assert_true(gold, "the combo chop's arc is gold")


func test_interrupted_light_opens_no_combo() -> void:
	await _add_dummy(-170)
	await _press("attack_light")
	player.machine.change_to(&"Move")  # the swing was cut short (e.g. by a hit)
	await step(2)
	await _press("attack_heavy")
	await step(100)
	assert_near(dummy.health.max_health - dummy.health.current, player.heavy_damage, 0.001, "no combo: normal heavy")


func test_two_heavies_after_a_light_only_double_the_first() -> void:
	await _add_dummy(-170)
	player.stamina.max_stamina = 500.0
	player.stamina.current = 500.0
	var light := player.light_damage
	var heavy := player.heavy_damage
	await _press("attack_light")
	await step(6)
	await _press("attack_heavy")
	for i in 200:
		await step(1)
		if player.machine.is_in(&"Attack") and player.sprite.animation == &"attack_heavy" and player.sprite.frame >= 4:
			break
	await _press("attack_heavy")  # queue a second heavy
	await step(200)
	assert_near(dummy.health.max_health - dummy.health.current, light + 3.0 * heavy, 0.001, "light + 2× heavy + 1× heavy")


func test_rolling_or_switching_weapon_breaks_the_combo() -> void:
	await _add_dummy(-170)
	player.combo_time_left = player.combo_window  # as if a light swing just ended
	await _press("switch_weapon")
	await step(1)
	assert_near(player.combo_time_left, 0.0, 0.001, "switching weapon ends the combo window")
	player.combo_time_left = player.combo_window
	player.machine.change_to(&"Roll")
	await step(2)
	assert_near(player.combo_time_left, 0.0, 0.001, "a roll ends the combo window")
