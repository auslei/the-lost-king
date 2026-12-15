extends TestCase
## Roll, block, parry. Player stands at x = -200 facing right.
## "In front" hits come from x = -180, "behind" hits from x = -220.

const ACTIONS := ["move_left", "move_right", "jump", "attack_light", "attack_heavy", "dodge", "block", "parry"]
const FRONT := Vector2(-180, -20)
const BEHIND := Vector2(-220, -20)

var world: Node2D
var player: Player


func before_each() -> void:
	world = Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1200, 32)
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


func _hit(damage: float, from: Vector2) -> void:
	player.hurtbox.receive_hit(make_hit(world, damage, from))


# ---------- Roll ----------

func test_roll_moves_and_costs_stamina() -> void:
	await _press("dodge")
	assert_true(player.machine.is_in(&"Roll"), "should be rolling")
	assert_near(player.stamina.current, 100.0 - player.roll_stamina, 0.5, "roll spends stamina")
	await step(30)
	assert_true(player.position.x > -170.0, "rolled forward (got x=%.1f)" % player.position.x)
	assert_true(player.machine.is_in(&"Move"), "back to Move after the roll")


func test_roll_goes_in_held_direction() -> void:
	Input.action_press("move_left")
	await _press("dodge")
	await step(20)
	assert_true(player.position.x < -230.0, "rolled left")
	assert_true(player.facing() == -1.0, "turned to face the roll")


func test_roll_iframes_ignore_hits() -> void:
	await _press("dodge")
	await step(5)  # mid-roll: inside the invincible window
	_hit(30.0, FRONT)
	assert_near(player.health.current, 100.0, 0.001, "no damage during i-frames")
	assert_true(player.machine.is_in(&"Roll"), "roll not interrupted")


func test_roll_late_part_is_not_invincible() -> void:
	await _press("dodge")
	await step(21)  # 0.35 s: i-frames ended at 0.3 s, roll ends at 0.4 s
	_hit(30.0, FRONT)
	assert_near(player.health.current, 70.0, 0.001, "hit at the end of a roll lands")


func test_no_roll_without_stamina() -> void:
	player.stamina.try_spend(1000.0)
	await _press("dodge")
	assert_true(player.machine.is_in(&"Move"), "empty stamina: no roll")


# ---------- Block ----------

func test_block_from_front_reduces_damage_and_costs_stamina() -> void:
	Input.action_press("block")
	await step(2)
	assert_true(player.machine.is_in(&"Block"), "holding block")
	_hit(20.0, FRONT)
	assert_near(player.health.current, 100.0 - 20.0 * player.block_damage_taken, 0.001, "only chip damage")
	assert_near(player.stamina.current, 100.0 - 20.0 * player.block_stamina_per_damage, 0.5, "stamina pays for the block")
	assert_true(player.machine.is_in(&"Block"), "still blocking")


func test_block_does_not_cover_your_back() -> void:
	Input.action_press("block")
	await step(2)
	_hit(20.0, BEHIND)
	assert_near(player.health.current, 80.0, 0.001, "full damage from behind")
	assert_true(player.machine.is_in(&"Hurt"), "staggered")


func test_guard_break_when_stamina_runs_out() -> void:
	Input.action_press("block")
	await step(2)
	player.stamina.try_spend(90.0)  # 10 left; blocking 20 damage needs 24
	_hit(20.0, FRONT)
	assert_true(player.machine.is_in(&"Hurt"), "guard broken: stunned")
	assert_near(player.stamina.current, 0.0, 0.001, "stamina emptied")
	await step(int(player.hurt_time * 60) + 5)
	assert_true(player.machine.is_in(&"Hurt"), "guard break stuns longer than a normal hit")


func test_block_release_returns_to_move() -> void:
	Input.action_press("block")
	await step(2)
	Input.action_release("block")
	await step(2)
	assert_true(player.machine.is_in(&"Move"), "letting go ends the block")


func test_block_does_not_turn_around() -> void:
	Input.action_press("block")
	await step(2)
	Input.action_press("move_left")
	await step(10)
	assert_true(player.facing() == 1.0, "still facing right while backing off")
	assert_true(player.position.x < -200.0, "but walks backwards")


func test_block_slows_stamina_regen() -> void:
	Input.action_press("block")
	await step(2)
	assert_near(player.stamina.regen_multiplier, player.block_regen_multiplier, 0.001, "slower regen while blocking")
	Input.action_release("block")
	await step(2)
	assert_near(player.stamina.regen_multiplier, 1.0, 0.001, "normal regen after")


# ---------- Parry ----------

func test_parry_in_window_cancels_hit_and_staggers_attacker() -> void:
	var dummy: TrainingDummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(-170, 0)
	world.add_child(dummy)
	await step(1)
	await _press("parry")
	assert_true(player.machine.is_in(&"Parry"), "parrying")
	player.hurtbox.receive_hit(dummy.hitbox)  # the dummy's swing arrives inside the window
	assert_near(player.health.current, 100.0, 0.001, "parried: no damage")
	assert_true(dummy.is_staggered(), "attacker stunned")


func test_parry_too_late_takes_full_hit() -> void:
	await _press("parry")
	await step(12)  # 0.2 s: window (0.15 s) is over
	_hit(20.0, FRONT)
	assert_near(player.health.current, 80.0, 0.001, "mistimed parry: full damage")
	assert_true(player.machine.is_in(&"Hurt"), "and a stagger")


func test_parry_does_not_cover_your_back() -> void:
	await _press("parry")
	_hit(20.0, BEHIND)
	assert_near(player.health.current, 80.0, 0.001, "parry only works facing the attack")


func test_critical_hit_on_staggered_dummy_then_normal() -> void:
	var dummy: TrainingDummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(-170, 0)
	world.add_child(dummy)
	await step(1)
	dummy.on_parried()
	dummy.hurtbox.receive_hit(make_hit(world, 10.0, FRONT))
	assert_near(dummy.health.max_health - dummy.health.current, 10.0 * dummy.critical_multiplier, 0.001, "first hit is critical")
	assert_true(not dummy.is_staggered(), "riposte ends the stun")
	dummy.hurtbox.receive_hit(make_hit(world, 10.0, FRONT))
	assert_near(dummy.health.max_health - dummy.health.current, 10.0 * dummy.critical_multiplier + 10.0, 0.001, "second hit is normal")


func test_parry_against_real_attacking_dummy() -> void:
	var dummy: TrainingDummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(-170, 0)
	dummy.attacks = true
	dummy.attack_interval = 0.5
	world.add_child(dummy)
	await step(27)  # swing comes at 0.5 s (30 frames); press parry just before
	await _press("parry")
	await step(10)
	assert_near(player.health.current, 100.0, 0.001, "well-timed parry: no damage")
	assert_true(dummy.is_staggered(), "dummy is stunned")


func test_successful_parry_allows_quick_riposte() -> void:
	var dummy: TrainingDummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.position = Vector2(-170, 0)
	world.add_child(dummy)
	await step(1)
	await _press("parry")
	player.hurtbox.receive_hit(dummy.hitbox)
	await step(6)  # 0.1 s later
	assert_true(player.machine.is_in(&"Move"), "free to act soon after a successful parry")
	await _press("attack_light")
	await step(30)
	assert_near(dummy.health.max_health - dummy.health.current, player.light_damage * dummy.critical_multiplier, 0.001,
		"riposte lands as a critical")


func test_whiffed_parry_keeps_full_recovery() -> void:
	await _press("parry")
	await step(12)  # 0.2 s in, nothing parried
	assert_true(player.machine.is_in(&"Parry"), "still recovering from a missed parry")
