extends TestCase
## The Bell Warden boss: swing, slam, toll (phase 2), the shock wave, phases, rewards.
## A flat floor (top y = 0); the knight stands at x = 0, the warden is placed per test.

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


func _warden(x: float) -> BellWarden:
	var w: BellWarden = load("res://scenes/bosses/bell_warden.tscn").instantiate()
	w.position = Vector2(x, 0)
	world.add_child(w)
	return w


## A warden that is awake and already doing `move` (skips the walk-up).
func _doing(x: float, move: StringName, phase := 1) -> BellWarden:
	var w := _warden(x)
	await step(2)
	w.awake = true
	w.phase = phase
	w.machine.change_to(move)
	return w


func _hit(e: Enemy, damage: float) -> void:
	e.hurtbox.receive_hit(make_hit(world, damage, e.global_position + Vector2(-20, -30)))


func _lost() -> float:
	return player.health.max_health - player.health.current


## Runs up to `frames` steps; true if the boss was ever in `state`.
func _was_in(e: Enemy, state: StringName, frames: int) -> bool:
	for i in frames:
		await step(1)
		if e.machine.is_in(state):
			return true
	return false


## Steps until the knight has lost health; returns how many frames it took (-1 = never).
func _frames_until_hurt(most: int) -> int:
	for i in most:
		await step(1)
		if _lost() > 0.0:
			return i
	return -1


func _waves() -> Array:
	return world.get_children().filter(func(n): return n is ShockWave and not n.is_queued_for_deletion())


# ---------- Waking ----------

func test_asleep_until_woken() -> void:
	var w := _warden(60)
	await step(90)
	assert_true(w.machine.is_in(&"Asleep"), "sleeps with the knight right next to him")
	assert_near(w.position.x, 60.0, 0.5, "doesn't move")
	assert_near(_lost(), 0.0, 0.001, "doesn't hurt")
	_hit(w, 40.0)
	assert_near(w.health.current, w.health.max_health, 0.001, "asleep: can't be hurt")
	var woke := [false]
	w.woke.connect(func(): woke[0] = true)
	w.wake()
	assert_true(woke[0] and w.awake, "woke signal")
	assert_true(w.machine.is_in(&"Stalk"), "starts walking")
	_hit(w, 40.0)
	assert_true(w.health.current < w.health.max_health, "awake: he can be hurt")


func test_the_scene_is_set_up_as_the_plan_says() -> void:
	var w := _warden(200)
	await step(2)
	assert_true(w.boss_id == "bell_warden" and w.display_name == "The Bell Warden", "id and name")
	assert_true(w.ashes_reward >= 500 and w.rare_shard_reward >= 2 and w.drop_weapon == null, "rewards, no weapon")
	assert_true(w.is_in_group("boss"), "in the boss group (the HUD and fog gate look there)")
	for anim in [&"walk", &"swing", &"slam"]:
		assert_true(w.sprite.sprite_frames.get_frame_count(anim) == 4, "4 frames of %s" % anim)
	assert_true(w.sprite.sprite_frames.has_animation(&"death"), "has a death puff")
	assert_true(not w.sprite.centered and w.sprite.offset == Vector2(-39, -131), "feet anchor")


# ---------- Swing ----------

func test_swing_winds_up_hits_then_leaves_him_open() -> void:
	var w := await _doing(60, &"Swing")
	await step(int(w.telegraph_time * 60) - 6)
	assert_near(_lost(), 0.0, 0.001, "no damage during the wind-up")
	assert_true(not w.hitbox.is_active(), "bell not live yet")
	await step(12)
	assert_near(_lost(), w.attack_damage, 0.001, "the swing lands")
	await step(int(w.strike_time * 60) + 4)
	assert_true(w.machine.is_in(&"Swing") and not w.hitbox.is_active(), "recovering: still in the move, bell no longer live")
	assert_true(await _was_in(w, &"Stalk", int(w.recover_time * 60) + 10), "then walks again")
	assert_near(_lost(), w.attack_damage, 0.001, "one swing = one hit")


func test_swing_misses_out_of_reach() -> void:
	var w := await _doing(130, &"Swing")
	await step(int((w.telegraph_time + w.strike_time) * 60) + 10)
	assert_near(_lost(), 0.0, 0.001, "too far: the bell passes in front of him")


func test_swing_misses_behind_him() -> void:
	var w := await _doing(60, &"Swing")
	await step(5)
	player.global_position.x = 100.0  # the knight gets behind him during the wind-up
	await step(int((w.telegraph_time + w.strike_time) * 60) + 10)
	assert_near(_lost(), 0.0, 0.001, "the arc is only in front")


# ---------- Slam ----------

func test_slam_has_a_long_windup_hits_hard_and_recovers_slowly() -> void:
	var w := await _doing(34, &"Slam")
	assert_true(w.slam_windup > w.telegraph_time, "longer wind-up than the swing")
	await step(int(w.slam_windup * 60) - 6)
	assert_near(_lost(), 0.0, 0.001, "no damage while the bell is overhead")
	await step(12)
	assert_near(_lost(), w.slam_damage, 0.001, "the slam lands")
	assert_true(w.slam_damage > w.attack_damage, "it is his heaviest hit")
	await step(int(w.slam_hit_time * 60) + 4)
	assert_true(w.machine.is_in(&"Slam") and not w.slam_hitbox.is_active(), "bell stuck: open")
	assert_true(not await _was_in(w, &"Stalk", int(w.slam_recover * 60) - 20), "a long recovery")
	assert_true(await _was_in(w, &"Stalk", 40), "then walks again")


func test_slam_only_reaches_just_in_front() -> void:
	var w := await _doing(68, &"Slam")  # a swing would reach here
	await step(int((w.slam_windup + w.slam_hit_time) * 60) + 10)
	assert_near(_lost(), 0.0, 0.001, "the slam is short")


# ---------- Picking a move ----------

func test_close_up_he_slams_or_swings() -> void:
	var w := _warden(30)
	w.slam_chance = 1.0
	w.move_cooldown = 0.1
	await step(2)
	w.wake()
	assert_true(await _was_in(w, &"Slam", 30), "very close, slam_chance 1: slam")
	w.slam_chance = 0.0
	w.machine.change_to(&"Stalk")
	assert_true(await _was_in(w, &"Swing", 30), "very close, slam_chance 0: swing")


func test_at_mid_range_he_swings_and_far_away_he_walks() -> void:
	var w := _warden(300)
	w.slam_chance = 1.0
	w.move_cooldown = 0.1
	await step(2)
	w.wake()
	assert_true(not await _was_in(w, &"Swing", 60), "far: no move yet")
	assert_true(w.machine.is_in(&"Stalk") and w.position.x < 300.0, "he walks closer (x %.0f)" % w.position.x)
	assert_true(w.chase_speed < 80.0, "slower than the Hellcat")
	w.position.x = 64.0
	assert_true(await _was_in(w, &"Swing", 30), "in swing reach but too far to slam: swing")


# ---------- Toll and the shock wave ----------

func test_no_toll_in_phase_one() -> void:
	var w := _warden(300)
	w.toll_chance = 1.0
	await step(2)
	w.wake()
	assert_true(not await _was_in(w, &"Toll", 200), "phase 1 never tolls")
	assert_true(_waves().is_empty(), "no waves")


func test_phase_two_toll_sends_a_wave_both_ways_that_cannot_be_blocked() -> void:
	var w := _warden(300)
	await step(2)
	w.wake()
	w.phase = 2
	assert_true(await _was_in(w, &"Toll", 120), "far away in phase 2: he tolls")
	Input.action_press("block")
	await step(int(w.toll_windup / w.tempo() * 60) + 4)
	var waves := _waves()
	assert_true(waves.size() == 2, "two waves (%d)" % waves.size())
	if waves.size() == 2:
		assert_true(waves[0].unblockable and waves[1].unblockable, "unblockable")
		assert_true(waves[0].position.x < w.position.x and waves[1].position.x > w.position.x,"one runs left, one right")
	assert_true(await _frames_until_hurt(150) >= 0, "the wave reaches the standing knight")
	Input.action_release("block")
	assert_near(_lost(), w.wave_damage, 0.001, "full damage through a raised shield")
	assert_true(await _was_in(w, &"Stalk", 60), "then he walks again")
	assert_true(not await _was_in(w, &"Toll", 100), "no second toll straight away (cooldown)")


func test_wave_misses_a_knight_in_the_air() -> void:
	var wave := ShockWave.spawn(world, Vector2(-40, 0), 1.0, 22.0, 200.0, 400.0)
	player.global_position.y = -150.0  # as if he jumped
	await step(18)
	assert_true(wave.position.x > 12.0, "the wave has passed under him (x %.0f)" % wave.position.x)
	assert_near(_lost(), 0.0, 0.001, "jumped over it")


func test_wave_hurts_once_and_runs_on() -> void:
	var wave := ShockWave.spawn(world, Vector2(-40, 0), 1.0, 22.0, 200.0, 400.0)
	await step(30)
	assert_near(_lost(), 22.0, 0.001, "one hit as it passes through")
	assert_true(is_instance_valid(wave) and wave.position.x > 40.0, "it keeps running")


func test_wave_ends_at_a_wall_or_after_its_run() -> void:
	_box(Rect2(120, -200, 32, 200))  # a wall
	ShockWave.spawn(world, Vector2(30, 0), 1.0, 22.0, 200.0, 2000.0)
	var short := ShockWave.spawn(world, Vector2(-30, 0), -1.0, 22.0, 200.0, 60.0)
	await step(12)
	assert_true(is_instance_valid(short) and short.position.x < -60.0, "runs along the ground")
	await step(48)
	assert_true(_waves().is_empty(), "both are gone: one hit the wall, one ran out")


# ---------- Phase 2 ----------

func test_phase_two_at_half_health_with_a_roar() -> void:
	var w := _warden(300)
	await step(2)
	w.wake()
	_hit(w, w.health.max_health * 0.4)
	assert_true(w.phase == 1 and is_equal_approx(w.tempo(), 1.0), "60% health: still phase 1")
	var changed := [0]
	w.phase_changed.connect(func(p): changed[0] = p)
	_hit(w, w.health.max_health * 0.15)
	assert_true(w.phase == 2 and changed[0] == 2, "45% health: phase 2")
	assert_true(w.machine.is_in(&"Roar") and w.hurtbox.invincible, "roars, can't be hurt meanwhile")
	assert_near(w.tempo(), w.phase_two_tempo, 0.001, "faster")
	await step(int(w.roar_time * 60) + 4)
	assert_true(not w.hurtbox.invincible and not w.machine.is_in(&"Roar"), "the roar ends")


func test_phase_two_moves_come_out_faster() -> void:
	await _doing(60, &"Swing")
	var slow := await _frames_until_hurt(120)
	player.health.restore_full()
	await _doing(-60, &"Swing", 2)
	var fast := await _frames_until_hurt(120)
	assert_true(slow > 0 and fast > 0 and fast < slow - 5, "phase 2 swing lands sooner (%d vs %d frames)" % [fast, slow])


# ---------- Parry ----------

func test_parry_staggers_him_on_one_knee() -> void:
	var w := await _doing(60, &"Swing")
	await step(int(w.telegraph_time * 60) + 3)
	assert_true(w.hitbox.is_active(), "mid-swing")
	w.on_parried()
	assert_true(w.machine.is_in(&"Stagger"), "stunned")
	assert_true(not w.hitbox.is_active() and not w.slam_hitbox.is_active(), "bell switched off")
	assert_true(w.sprite.animation == &"slam" and w.sprite.frame == 3, "the kneeling picture")
	assert_true(await _was_in(w, &"Stalk", int(w.stagger_time * 60) + 10), "then gets up")


# ---------- Defeat ----------

func test_defeat_pays_at_once_and_saves() -> void:
	var w := _warden(200)
	await step(2)
	w.wake()
	_hit(w, 100000.0)
	assert_true("bell_warden" in GameState.defeated_bosses, "recorded as beaten")
	assert_true(GameState.ashes == w.ashes_reward and GameState.rare_shards == w.rare_shard_reward, "paid straight into the wallet")
	assert_true(drops(world).ashes == 0, "nothing left on the ground to lose")
	GameState.reset()
	GameState.load_game()
	assert_true("bell_warden" in GameState.defeated_bosses, "saved")


func test_a_beaten_warden_does_not_come_back() -> void:
	GameState.defeated_bosses.append("bell_warden")
	var w := _warden(200)
	await step(1)
	assert_true(not is_instance_valid(w), "removed on load")


# ---------- His body ----------

func test_he_is_not_solid_so_the_knight_is_never_pinned_to_a_wall() -> void:
	_box(Rect2(-60, -200, 32, 200))  # a wall just behind the knight
	var w := _warden(40)
	await step(2)
	assert_true(not w.get_collision_layer_value(3) and not w.get_collision_mask_value(2), "bosses are not solid")
	w.wake()
	Input.action_press("move_right")
	await step(45)
	assert_true(player.global_position.x > w.global_position.x + 10.0,
		"the knight walked out past him (knight %.0f, warden %.0f)" % [player.global_position.x, w.global_position.x])
