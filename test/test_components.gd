extends TestCase
## Health and Stamina on their own, without a scene.

var health: Health
var stamina: Stamina


func before_each() -> void:
	health = Health.new()
	health.max_health = 100.0
	health._ready()
	stamina = Stamina.new()
	stamina.max_stamina = 100.0
	stamina.regen_rate = 50.0
	stamina.regen_delay = 0.5
	stamina._ready()


func after_each() -> void:
	health.free()
	stamina.free()


# ---- Health ----

func test_damage_lowers_health() -> void:
	var dealt := health.take_damage(30.0)
	assert_near(health.current, 70.0, 0.001, "health after 30 damage")
	assert_near(dealt, 30.0, 0.001, "reports damage dealt")


func test_damage_never_goes_below_zero_and_dies_once() -> void:
	var deaths := [0]
	health.died.connect(func(): deaths[0] += 1)
	var dealt := health.take_damage(150.0)
	assert_near(health.current, 0.0, 0.001, "health stops at 0")
	assert_near(dealt, 100.0, 0.001, "only the remaining 100 counts as dealt")
	health.take_damage(10.0)
	assert_true(deaths[0] == 1, "died should fire exactly once (fired %d)" % deaths[0])


func test_dead_ignores_damage_and_healing() -> void:
	health.take_damage(100.0)
	assert_near(health.take_damage(5.0), 0.0, 0.001, "no damage dealt to the dead")
	health.heal(50.0)
	assert_true(health.is_dead(), "healing does not revive")


func test_heal_caps_at_max() -> void:
	health.take_damage(10.0)
	health.heal(50.0)
	assert_near(health.current, 100.0, 0.001, "heal stops at max")


func test_zero_or_negative_damage_does_nothing() -> void:
	health.take_damage(0.0)
	health.take_damage(-5.0)
	assert_near(health.current, 100.0, 0.001, "no change")


# ---- Stamina ----

func test_spend_with_enough_stamina() -> void:
	assert_true(stamina.try_spend(30.0), "spending should succeed")
	assert_near(stamina.current, 70.0, 0.001, "stamina after spending 30")


func test_spend_more_than_left_still_allowed_and_empties() -> void:
	stamina.try_spend(90.0)
	assert_true(stamina.try_spend(30.0), "one last action allowed while any stamina is left")
	assert_near(stamina.current, 0.0, 0.001, "stamina hits 0, not negative")


func test_spend_at_zero_is_refused() -> void:
	stamina.try_spend(100.0)
	assert_true(not stamina.try_spend(1.0), "no stamina, no action")


func test_regen_waits_for_delay_then_refills() -> void:
	stamina.try_spend(50.0)
	stamina.tick(0.4)
	assert_near(stamina.current, 50.0, 0.001, "no refill during the delay")
	stamina.tick(0.2)  # delay now over
	stamina.tick(0.2)  # 0.2 s * 50/s = 10
	assert_near(stamina.current, 60.0, 0.001, "refills after the delay")


func test_regen_stops_at_max() -> void:
	stamina.try_spend(10.0)
	for i in 100:
		stamina.tick(0.1)
	assert_near(stamina.current, 100.0, 0.001, "stamina caps at max")



# ---- Hitbox ----

func _hitbox_world() -> Array:
	var w := Node2D.new()
	var hit := Hitbox.new()
	var hs := CollisionShape2D.new()
	var r1 := RectangleShape2D.new()
	r1.size = Vector2(20, 20)
	hs.shape = r1
	hit.add_child(hs)
	hit.collision_mask = 16
	var hurt := Hurtbox.new()
	var us := CollisionShape2D.new()
	var r2 := RectangleShape2D.new()
	r2.size = Vector2(20, 20)
	us.shape = r2
	hurt.add_child(us)
	hurt.collision_layer = 16
	w.add_child(hit)
	w.add_child(hurt)
	tree.root.add_child(w)
	var count := [0]
	hurt.hurt.connect(func(_h): count[0] += 1)
	return [w, hit, hurt, count]


func test_hitbox_hits_overlapping_target_once_per_activation() -> void:
	var t := _hitbox_world()
	await step(3)
	t[1].activate(5.0)
	assert_true(t[1].is_active(), "on immediately")
	await step(5)
	assert_true(t[3][0] == 1, "one hit per activation (got %d)" % t[3][0])
	t[1].activate(5.0)  # re-activate while already on and still overlapping
	await step(3)
	assert_true(t[3][0] == 2, "a new activation hits again (got %d)" % t[3][0])
	t[0].queue_free()


func test_inactive_hitbox_does_not_hit() -> void:
	var t := _hitbox_world()
	await step(5)
	assert_true(t[3][0] == 0, "switched off: no hits")
	t[1].activate(5.0)
	t[1].deactivate()
	await step(3)
	assert_true(t[3][0] == 0, "switched off again before the next frame: no hits")
	t[0].queue_free()
