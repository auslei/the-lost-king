extends TestCase
## Deserter: walks like a skeleton, thrusts a long spear, and his shield stops hits
## from the side he faces — except from behind, while he attacks or is stunned, or
## when the hit is strong enough to break his guard.
## Floor top is y = 0 (x -800..800, a pit beyond). The knight stands at x = 0.

const DESERTER := "res://scenes/enemies/deserter.tscn"
const SPARK := preload("res://scripts/fx/spark.gd")

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	_floor(0.0, 1600.0)
	player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	tree.root.add_child(world)
	await step(5)


func after_each() -> void:
	world.queue_free()
	await step(1)
	clear_audio()


## A piece of floor `width` px wide, its middle at x = `middle`, its top at y = 0.
func _floor(middle: float, width: float) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 32)
	shape.shape = rect
	shape.position = Vector2(middle, 16)
	body.add_child(shape)
	world.add_child(body)


func _deserter(x: float) -> Enemy:
	var e: Enemy = load(DESERTER).instantiate()
	e.position = Vector2(x, 0)
	world.add_child(e)
	return e


func _wait_for(e: Enemy, state: StringName, max_frames := 180) -> void:
	for i in max_frames:
		if e.machine.is_in(state):
			return
		await step(1)


## The Attack state's phase (0 wind-up, 1 strike, 2 recover).
func _phase(e: Enemy) -> int:
	return e.machine.current._phase


func _wait_for_phase(e: Enemy, phase: int, max_frames := 120) -> void:
	for i in max_frames:
		if e.machine.is_in(&"Attack") and _phase(e) == phase:
			return
		await step(1)


## A fake hit on him: from the side he faces (`front`) or from behind.
func _hit(e: Enemy, damage: float, front: bool) -> void:
	var side := e.facing() if front else -e.facing()
	e.hurtbox.receive_hit(make_hit(world, damage, e.global_position + Vector2(side * 20.0, -20)))


func _sparks(e: Enemy) -> int:
	return e.get_children().filter(func(c): return c.get_script() == SPARK).size()


# ---------- Walking ----------

func test_a_deserter_patrols_while_the_knight_is_far() -> void:
	var e := _deserter(400)
	await step(120)
	assert_true(e.machine.is_in(&"Patrol"), "far knight: keeps pacing")
	assert_true(absf(e.position.x - 400.0) > 1.0, "he walks")
	assert_true(e.sprite.animation == &"walk", "with the walk animation")
	assert_near(player.health.current, player.health.max_health, 0.001, "no damage")


func test_a_deserter_chases_a_knight_he_sees_and_gives_up_on_one_who_runs() -> void:
	var e := _deserter(120)
	await step(4)
	assert_true(e.machine.is_in(&"Chase"), "spotted the knight")
	assert_true(e.facing() < 0.0, "and faces him")
	player.global_position.x = -400
	await step(3)
	assert_true(e.machine.is_in(&"Patrol"), "lost interest in a knight far away")


func test_a_deserter_is_solid_and_about_as_tough_as_a_skeleton() -> void:
	var e := _deserter(400)
	await step(2)
	assert_true(e.get_collision_layer_value(3), "blocks the knight like a skeleton")
	var skeleton: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	assert_near(e.health.max_health, skeleton.get_node("Health").max_health, 20.0, "health around a skeleton's")
	skeleton.free()


func test_a_patrolling_deserter_turns_at_a_ledge() -> void:
	var e := _deserter(780)  # the floor ends at x = 800
	var furthest := 0.0
	for i in 300:
		await step(1)
		furthest = maxf(furthest, e.global_position.x)
	assert_true(furthest <= 800.0, "never walked past the edge (x %.0f)" % furthest)
	assert_true(e.is_on_floor(), "still standing on the floor")


func test_a_chasing_deserter_waits_at_a_ledge() -> void:
	_floor(1000.0, 200.0)  # an island past a 100 px pit (x 900..1100)
	player.global_position = Vector2(920, 0)
	var e := _deserter(790)
	await step(200)
	assert_true(e.machine.is_in(&"Chase"), "he wants to get to the knight")
	assert_true(e.global_position.x <= 800.0 and e.is_on_floor(), "but stops at the edge (x %.0f)" % e.global_position.x)


# ---------- The shield ----------

func test_the_shield_stops_a_light_hit_from_the_front_while_he_patrols() -> void:
	var e := _deserter(400)
	await step(5)
	var full := e.health.current
	_hit(e, 10.0, true)
	assert_near(e.health.current, full, 0.001, "no damage")
	assert_true(e.machine.is_in(&"Chase"), "but now he comes looking (like any monster hit from afar)")
	assert_true(_sparks(e) == 1, "a spark shows the block")


func test_the_shield_stops_a_light_hit_from_the_front_while_he_chases() -> void:
	var e := _deserter(120)
	await _wait_for(e, &"Chase")
	var full := e.health.current
	_hit(e, 10.0, true)
	assert_near(e.health.current, full, 0.001, "no damage")


func test_a_hit_in_the_back_gets_past_the_shield() -> void:
	var e := _deserter(400)
	await step(5)
	var full := e.health.current
	_hit(e, 10.0, false)
	assert_near(e.health.current, full - 10.0, 0.001, "full damage from behind")
	assert_true(_sparks(e) == 0, "no block spark")


func test_the_lances_heavy_attack_breaks_the_guard_and_its_light_attack_does_not() -> void:
	var e := _deserter(400)
	await step(5)
	assert_true(player.light_damage < e.guard_break_damage, "light (%.0f) is under the limit (%.0f)" % [player.light_damage, e.guard_break_damage])
	assert_true(player.heavy_damage >= e.guard_break_damage, "heavy (%.0f) is over it" % player.heavy_damage)


func test_a_hit_just_under_the_limit_is_blocked() -> void:
	var e := _deserter(400)
	await step(5)
	var full := e.health.current
	_hit(e, e.guard_break_damage - 0.5, true)
	assert_true(not e.machine.is_in(&"Stagger"), "guard holds")
	assert_near(e.health.current, full, 0.001, "no damage")


func test_a_guard_break_stuns_him_without_damage_and_the_next_hit_is_a_critical() -> void:
	var e := _deserter(400)
	await step(5)
	var full := e.health.current
	_hit(e, e.guard_break_damage, true)
	assert_true(e.machine.is_in(&"Stagger"), "guard broken: stunned")
	assert_near(e.health.current, full, 0.001, "the shield still took the blow itself")
	_hit(e, 10.0, true)
	assert_near(e.health.current, full - 10.0 * e.critical_multiplier, 0.001, "a stunned deserter cannot block: critical hit")
	assert_true(e.machine.is_in(&"Chase"), "the critical ends the stun")


func test_a_guard_break_from_behind_is_just_a_normal_hit() -> void:
	var e := _deserter(400)
	await step(5)
	var full := e.health.current
	_hit(e, e.guard_break_damage, false)
	assert_near(e.health.current, full - e.guard_break_damage, 0.001, "full damage")
	assert_true(not e.machine.is_in(&"Stagger"), "no stun: there was no guard to break")


func test_the_stun_wears_off_and_the_shield_is_back() -> void:
	var e := _deserter(400)
	await step(5)
	_hit(e, e.guard_break_damage, true)
	await step(int(e.stagger_time * 60) + 5)
	assert_true(not e.machine.is_in(&"Stagger"), "stun over")
	var full := e.health.current
	_hit(e, 10.0, true)
	assert_near(e.health.current, full, 0.001, "blocking again")


# ---------- The spear ----------

func test_the_thrust_has_a_wind_up_a_strike_and_a_recovery() -> void:
	var e := _deserter(45)
	await _wait_for(e, &"Attack")
	assert_true(_phase(e) == 0, "starts with the wind-up")
	assert_true(e.sprite.animation == &"attack" and e.sprite.frame == 1, "shows the wind-up frame")
	assert_true(not e.hitbox.is_active(), "spear not dangerous yet")
	await step(int(e.telegraph_time * 60) - 4)
	assert_true(_phase(e) == 0, "still winding up")
	assert_near(player.health.current, player.health.max_health, 0.001, "no damage during the wind-up")
	await _wait_for_phase(e, 1)
	await step(1)
	assert_true(e.sprite.frame == 2 and e.hitbox.is_active(), "the thrust frame, spear live")
	await _wait_for_phase(e, 2)
	await step(1)
	assert_true(e.sprite.frame == 3 and not e.hitbox.is_active(), "the recover frame, spear off")
	assert_near(player.health.current, player.health.max_health - e.attack_damage, 0.001, "the thrust hit once")
	await step(int(e.recover_time * 60) + 4)
	assert_true(not e.machine.is_in(&"Attack") or _phase(e) != 2, "the recovery ends")
	assert_true(e.sprite.animation in [&"walk", &"attack"], "and he carries on")


func test_the_spear_reaches_further_than_a_skeletons_sword() -> void:
	var e := _deserter(120)
	var skeleton: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	assert_true(e.attack_range > skeleton.attack_range, "he strikes from further away (%.0f vs %.0f)" % [e.attack_range, skeleton.attack_range])
	skeleton.free()
	await _wait_for_phase(e, 2, 400)
	assert_true(player.health.current < player.health.max_health, "the thrust landed")
	assert_true(e.global_position.x - player.global_position.x > 40.0, "from more than 40 px away (%.0f)" % (e.global_position.x - player.global_position.x))


func test_the_shield_is_down_while_he_winds_up_and_while_he_recovers() -> void:
	var e := _deserter(45)
	await _wait_for(e, &"Attack")
	var full := e.health.current
	_hit(e, 5.0, true)
	assert_near(e.health.current, full - 5.0, 0.001, "hit from the front during the wind-up")
	await _wait_for_phase(e, 2)
	_hit(e, 5.0, true)
	assert_near(e.health.current, full - 10.0, 0.001, "and during the recovery")
	_hit(e, e.guard_break_damage, true)
	assert_true(not e.machine.is_in(&"Stagger"), "a strong hit then is plain damage, not a guard break")


func test_a_thrust_misses_a_knight_who_got_away() -> void:
	var e := _deserter(45)
	await _wait_for(e, &"Attack")
	player.global_position.x = -300
	await _wait_for_phase(e, 2)
	assert_near(player.health.current, player.health.max_health, 0.001, "nothing in front of the spear: no damage")


func test_a_parried_thrust_stuns_him() -> void:
	var e := _deserter(45)
	await _wait_for_phase(e, 1)
	e.on_parried()
	assert_true(e.machine.is_in(&"Stagger"), "parried: stunned")
	assert_true(not e.hitbox.is_active(), "spear off")


# ---------- Death ----------

func test_a_deserter_dies_drops_ashes_and_is_removed() -> void:
	var e := _deserter(400)
	await step(2)
	_hit(e, e.health.max_health, false)
	assert_true(e.machine.is_in(&"Dead"), "dead")
	assert_true(drops(world).ashes == e.ashes_reward, "drops his Ashes")
	assert_true(not e.get_collision_layer_value(3), "the smoke puff does not block the knight")
	await step(40)
	assert_true(not is_instance_valid(e), "removed after the death puff")
