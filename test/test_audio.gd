extends TestCase
## Audio: the right sound plays at the right moment, sounds go to the SFX bus,
## and level music keeps going (no restart, no second copy) when a level reloads.

const ARENA := "res://scenes/levels/arena.tscn"
const CEMETERY := "res://scenes/levels/cemetery.tscn"

var level: Level
## Every sound effect that started in the level during the test.
var heard: Array[AudioStreamPlayer2D] = []


func before_each() -> void:
	clear_audio()  # each test starts with no music playing
	heard.clear()
	await _load(ARENA)


func after_each() -> void:
	Input.action_release("jump")
	Input.action_release("block")
	if is_instance_valid(level):
		level.queue_free()
	var music := Music.current(tree.root)
	if music:
		music.queue_free()  # don't leave music running into other tests
	await step(1)


func _load(path: String) -> void:
	if is_instance_valid(level):
		level.queue_free()
		await step(1)
	GameState.set_flag("intro_seen")
	level = load(path).instantiate()
	level.child_entered_tree.connect(func(n): if n is AudioStreamPlayer2D: heard.append(n))
	tree.root.add_child(level)
	await step(3)


func _count(sound: AudioStream) -> int:
	return heard.filter(func(p): return is_instance_valid(p) and p.stream == sound).size()


func _find(sound: AudioStream) -> AudioStreamPlayer2D:
	for p in heard:
		if is_instance_valid(p) and p.stream == sound:
			return p
	return null


func test_music_and_sfx_buses_exist() -> void:
	assert_true(AudioServer.get_bus_index("Music") > 0, "Music bus")
	assert_true(AudioServer.get_bus_index("SFX") > 0, "SFX bus")


func test_jump_plays_the_jump_sound_on_the_sfx_bus() -> void:
	assert_true(_count(Sfx.JUMP) == 0, "quiet while standing")
	Input.action_press("jump")
	await step(3)
	Input.action_release("jump")
	assert_true(_count(Sfx.JUMP) == 1, "one jump sound (%d)" % _count(Sfx.JUMP))
	var p := _find(Sfx.JUMP)
	assert_true(p != null and p.bus == &"SFX", "on the SFX bus")


func test_heavy_attack_whooshes_deeper_than_light() -> void:
	var p := level.player
	p.machine.change_to(&"Attack", {"heavy": false})
	await step(1)
	var light := _find(Sfx.ATTACK)
	assert_true(light != null, "light attack makes a sound")
	await step(60)
	heard.clear()
	p.machine.change_to(&"Attack", {"heavy": true})
	await step(1)
	var heavy := _find(Sfx.ATTACK)
	assert_true(heavy != null, "heavy attack makes a sound")
	if light and heavy:
		assert_true(heavy.pitch_scale < light.pitch_scale, "heavy is deeper (%.2f < %.2f)" % [heavy.pitch_scale, light.pitch_scale])


func test_taking_a_hit_grunts_but_a_blocked_hit_does_not() -> void:
	var p := level.player
	Input.action_press("block")
	await step(20)  # well past the parry window: a plain block
	p.hurtbox.receive_hit(make_hit(level, 10.0, p.global_position + Vector2(20 * p.facing(), -20)))
	await step(1)
	assert_true(_count(Sfx.HURT) == 0, "blocked: no grunt")
	Input.action_release("block")
	await step(20)
	p.hurtbox.receive_hit(make_hit(level, 10.0, p.global_position + Vector2(20 * p.facing(), -20)))
	await step(1)
	assert_true(_count(Sfx.HURT) == 1, "hit: one grunt (%d)" % _count(Sfx.HURT))


func test_kill_sound_outlives_the_enemy() -> void:
	var skel: Enemy = level.get_node("Skeleton")
	skel.hurtbox.receive_hit(make_hit(level, 100000.0, skel.global_position + Vector2(-20, -20)))
	await step(1)
	var kill := _find(Sfx.KILL)
	assert_true(kill != null, "death sound plays")
	assert_true(kill != null and kill.get_parent() == level, "it sits on the level, not on the dying enemy")
	assert_true(_count(Sfx.HURT) == 0, "a killing blow has no grunt on top")


func test_a_hit_that_does_not_kill_grunts() -> void:
	var skel: Enemy = level.get_node("Skeleton")
	skel.hurtbox.receive_hit(make_hit(level, 1.0, skel.global_position + Vector2(-20, -20)))
	await step(1)
	assert_true(_count(Sfx.HURT) == 1 and _count(Sfx.KILL) == 0, "grunt, no death sound")
	var p := _find(Sfx.HURT)
	assert_true(p != null and p.pitch_scale > 1.0, "enemy grunt is higher-pitched")


func test_buried_skeleton_rising_plays_the_rise_sound() -> void:
	var buried: Enemy = level.get_node("BuriedSkeleton")
	assert_true(_count(Sfx.RISE) == 0, "quiet while you're far away")
	level.player.global_position = buried.global_position + Vector2(-60, -4)
	await step(5)
	assert_true(_count(Sfx.RISE) == 1, "rises with a sound (%d)" % _count(Sfx.RISE))


func test_arena_has_no_music() -> void:
	assert_true(Music.current(tree.root) == null, "no music in the debug room")


func test_cemetery_music_keeps_playing_through_a_reload() -> void:
	await _load(CEMETERY)
	var music := Music.current(tree.root)
	assert_true(music != null and music.playing, "Cemetery music is playing")
	assert_true(music != null and music.bus == &"Music", "on the Music bus")
	assert_true(music != null and music.stream == level.music, "the Cemetery's track")
	await _load(CEMETERY)  # like dying: a fresh copy of the level
	assert_true(Music.current(tree.root) == music, "same player: the track wasn't restarted")
	assert_true(tree.root.get_children().filter(func(n): return n.name.begins_with(Music.NODE_NAME)).size() == 1, "no second copy")


func test_a_different_track_replaces_the_music() -> void:
	await _load(CEMETERY)
	var music := Music.current(tree.root)
	Music.play(level, Sfx.RISE)
	assert_true(music.stream == Sfx.RISE and music.playing, "switched to the new track")


func test_music_keeps_playing_while_the_game_is_paused() -> void:
	await _load(CEMETERY)
	tree.paused = true  # what the shrine menu does
	var music := Music.current()
	assert_true(music.can_process(), "music isn't paused with the game")
	tree.paused = false


func test_two_calls_in_one_frame_make_one_player() -> void:
	Music.play(level, Sfx.RISE)
	Music.play(level, Sfx.RISE)
	await step(2)
	var players := tree.root.get_children().filter(func(n): return n is AudioStreamPlayer)
	assert_true(players.size() == 1, "one music player (%d) %s" % [players.size(), players.map(func(n): return [n.name, n.stream.resource_path if n.stream else ""])])


func test_a_level_without_music_stops_the_old_track() -> void:
	await _load(CEMETERY)
	assert_true(Music.current().playing, "Cemetery music on")
	await _load(ARENA)
	assert_true(not Music.current().playing, "Arena has no music: silence")
