extends TestCase
## Acceptance tests for docs/completed/sfx-refresh-20261223.md: every sound is its own recorded
## file, weapon types sound different, and new events have their own sounds.
## (Only the Orchestrator changes this file, with the plan.)

const ARENA := "res://scenes/levels/arena.tscn"
const NAMES := ["ATTACK", "ATTACK_SWING", "ATTACK_QUICK", "HURT", "JUMP", "ROLL", "STEP", "BLOCK", "PARRY", "DEATH",
		"DRINK", "PICKUP", "FOUND", "CHEST", "PORTAL", "CRUMBLE", "MENU_MOVE", "MENU_SELECT", "KILL", "RISE",
		"SHRIEK", "CAW", "GROWL", "SPIT", "SWOOP", "THROW", "SNORT", "IMPACT", "ROAR", "BELL"]

var level: Level
var heard: Array[AudioStream] = []


func before_each() -> void:
	heard.clear()
	GameState.set_flag("intro_seen")
	carry_all_weapons()
	level = load(ARENA).instantiate()
	level.child_entered_tree.connect(func(n): if n is AudioStreamPlayer2D: heard.append(n.stream))
	tree.root.add_child(level)
	await step(3)


func after_each() -> void:
	tree.paused = false
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(1)


func test_every_sound_is_its_own_recording() -> void:
	var sfx: Script = load("res://scripts/fx/sfx.gd")
	var consts: Dictionary = sfx.get_script_constant_map()
	var seen := {}
	for n in NAMES:
		assert_true(n in consts and consts[n] is AudioStream, "Sfx.%s is a sound" % n)
		if not (n in consts and consts[n] is AudioStream):
			continue
		var s: AudioStream = consts[n]
		assert_true(s.resource_path.ends_with(".wav"), "%s is one of the new files (%s)" % [n, s.resource_path])
		assert_true(not s.resource_path in seen, "%s has a file of its own" % n)
		seen[s.resource_path] = true
		assert_true(s.get_length() > 0.05 and s.get_length() < 3.0, "%s has a sensible length (%.2f s)" % [n, s.get_length()])
	var old := DirAccess.get_files_at("res://assets/audio/sfx")
	for f in old:
		assert_true(not f.ends_with(".ogg"), "no old sound left behind (%s)" % f)


func test_each_weapon_type_has_its_own_swing() -> void:
	var p := level.player
	var by_type := {}
	for i in p.arsenal.weapons.size():
		var w: Weapon = p.arsenal.current()
		heard.clear()
		p.machine.change_to(&"Attack", {"heavy": false})
		await step(1)
		# Only the three swing sounds count: a skeleton in the room may make a noise of its own.
		var swings := heard.filter(func(s): return s in [Sfx.ATTACK, Sfx.ATTACK_SWING, Sfx.ATTACK_QUICK])
		assert_true(swings.size() == 1, "%s swings with one sound (%d)" % [w.display_name, swings.size()])
		if swings.size() >= 1:
			by_type[w.type] = swings[0]
		p.machine.change_to(&"Move")
		await step(40)
		p.arsenal.switch_next()
	assert_true(by_type.get("thrust") == Sfx.ATTACK, "a thrust keeps the thrust sound")
	assert_true(by_type.get("swing") == Sfx.ATTACK_SWING, "a swing has the heavy whoosh")
	assert_true(by_type.get("quick") == Sfx.ATTACK_QUICK, "a quick weapon has the short one")


func test_a_chest_and_a_crumbling_wall_have_their_own_sounds() -> void:
	var chest: Chest = load("res://scenes/world/chest.tscn").instantiate()
	chest.once_id = "sound_test"
	chest.position = level.player.position + Vector2(40, 0)
	level.add_child(chest)
	await step(2)
	chest.open()
	await step(1)
	assert_true(Sfx.CHEST in heard, "a chest opens with its own sound")
	heard.clear()
	var wall: BreakableWall = load("res://scenes/world/breakable_wall.tscn").instantiate()
	wall.wall_id = "sound_test"
	wall.position = level.player.position + Vector2(80, -48)
	level.add_child(wall)
	await step(2)
	for i in wall.hits_to_break:
		var hit := make_hit(level.player, 10.0, wall.global_position)
		hit.owner = level.player
		wall.get_node("Hurtbox").receive_hit(hit)
	await step(1)
	assert_true(Sfx.CRUMBLE in heard and not Sfx.KILL in heard, "a wall crumbles with stones, not a death sound")


func test_the_portal_and_the_bell_have_their_own_sounds() -> void:
	var warden: Node2D = load("res://scenes/bosses/bell_warden.tscn").instantiate()
	warden.position = level.player.position + Vector2(200, 0)
	level.add_child(warden)
	await step(2)
	warden.ring()
	await step(1)
	assert_true(Sfx.BELL in heard, "the Warden's bell is a bell")
	warden.queue_free()
	var portal: Portal = load("res://scenes/world/portal.tscn").instantiate()
	portal.position = level.player.position
	level.add_child(portal)
	await step(2)
	var ask := portal.enter()
	await step(1)
	ask.choose(true)
	await step(2)
	var ui := tree.root.get_children().filter(func(n): return n is AudioStreamPlayer and n.stream == Sfx.PORTAL)
	assert_true(Sfx.PORTAL in heard or ui.size() == 1, "stepping through the portal has a sound")


func test_the_crow_caws_before_it_dives() -> void:
	var crow: Enemy = load("res://scenes/enemies/crow.tscn").instantiate()
	crow.position = level.player.position + Vector2(120, -80)
	level.add_child(crow)
	await step(2)
	crow.machine.change_to(&"Swoop", {"target": level.player.global_position})
	await step(1)
	assert_true(Sfx.CAW in heard, "the crow's warning is a caw")
