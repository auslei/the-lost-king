extends TestCase
## Acceptance tests for docs/completed/audio-refresh-20261222.md: a track per area,
## boss and village music, and the sounds that were missing.

const ARENA := "res://scenes/levels/arena.tscn"
const CEMETERY := "res://scenes/levels/cemetery.tscn"
const TITLE := "res://scenes/ui/title_screen.tscn"
const OLD_TRACK := "res://assets/audio/music/cemetery_loop.ogg"
const ACTIONS := ["block", "dodge", "drink", "move_right", "ui_down", "ui_accept"]

var level: Level
var title: Node
## Every positioned sound effect that started in the level during the test.
## (Noted as {stream, bus} when they start: a short sound may be over and freed before we count.)
var heard: Array[Dictionary] = []


func before_each() -> void:
	_clear_music()
	heard.clear()


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	if is_instance_valid(level):
		level.queue_free()
	if is_instance_valid(title):
		title.queue_free()
	_clear_music()
	await step(1)


func _clear_music() -> void:
	clear_audio()


func _load(path: String) -> void:
	GameState.set_flag("intro_seen")
	if is_instance_valid(level):
		level.free()  # a second load replaces the first, like a real reload
	level = load(path).instantiate()
	level.child_entered_tree.connect(func(n): if n is AudioStreamPlayer2D: heard.append({"stream": n.stream, "bus": n.bus}))
	tree.root.add_child(level)
	await step(3)


func _count(sound: AudioStream) -> int:
	return heard.filter(func(p): return p.stream == sound).size()


func _on_sfx_bus(sound: AudioStream) -> bool:
	return heard.any(func(p): return p.stream == sound and p.bus == &"SFX")


## Menu sounds have no place in the world: they are plain players on the tree root.
func _ui_count(sound: AudioStream) -> int:
	return tree.root.get_children().filter(func(n): return n is AudioStreamPlayer and n.stream == sound and n.bus == &"SFX").size()


func _now_playing() -> AudioStream:
	var music := Music.current(tree.root)
	return music.stream if music and music.playing else null


# ---------- 1. A track per place ----------

func test_title_and_cemetery_have_their_own_looping_tracks() -> void:
	title = load(TITLE).instantiate()
	tree.root.add_child(title)
	await step(2)
	var title_track: AudioStream = title.music
	assert_true(title_track != null and _now_playing() == title_track, "the title plays its track")
	title.queue_free()
	await step(1)
	await _load(CEMETERY)
	assert_true(level.music != null and _now_playing() == level.music, "the Cemetery plays its track")
	assert_true(level.music != title_track, "and it is a different one")
	assert_true(not ResourceLoader.exists(OLD_TRACK), "the old sci-fi loop is gone")
	for track in [title_track, level.music, level.boss_music, level.get_node("VillageMusic").track]:
		assert_true(track != null and track.get("loop") == true, "track loops (%s)" % (track.resource_path if track else "missing"))


# ---------- 2. Boss music ----------

func test_boss_track_plays_from_wake_to_death() -> void:
	await _load(CEMETERY)
	var cat: Boss = level.get_node("Hellcat")
	assert_true(level.boss_music != null and level.boss_music != level.music, "the Cemetery has a boss track")
	cat.wake()
	await step(2)
	assert_true(_now_playing() == level.boss_music, "boss awake: boss track")
	cat.hurtbox.receive_hit(make_hit(level, 100000.0, cat.global_position + Vector2(-20, -20)))
	await step(3)
	assert_true(_now_playing() == level.music, "boss dead: the level's track again")


# ---------- 3. Village music ----------

func test_village_track_plays_inside_hollowmere_only() -> void:
	await _load(CEMETERY)
	var village: AudioStream = level.get_node("VillageMusic").track
	assert_true(village != null and village != level.music and village != level.boss_music, "the village has its own track")
	level.player.global_position = Vector2(4300, -4)
	await step(4)
	assert_true(_now_playing() == village, "in Hollowmere: village track")
	level.player.global_position = Vector2(2900, -4)
	await step(4)
	assert_true(_now_playing() == level.music, "back in the Cemetery: its track")


# ---------- 4. The sounds that were missing ----------

func test_block_and_parry_have_their_own_sounds() -> void:
	await _load(ARENA)
	var p := level.player
	Input.action_press("block")
	await step(20)  # well past the parry window: a plain block
	p.hurtbox.receive_hit(make_hit(level, 10.0, p.global_position + Vector2(20 * p.facing(), -20)))
	await step(1)
	assert_true(_count(Sfx.BLOCK) == 1 and _on_sfx_bus(Sfx.BLOCK), "a blocked hit clangs")
	assert_true(_count(Sfx.PARRY) == 0, "no parry sound for a plain block")
	Input.action_release("block")
	await step(40)
	Input.action_press("block")
	await step(3)  # inside the parry window
	p.hurtbox.receive_hit(make_hit(level, 10.0, p.global_position + Vector2(20 * p.facing(), -20)))
	await step(1)
	assert_true(_count(Sfx.PARRY) == 1 and _on_sfx_bus(Sfx.PARRY), "a parry rings")
	assert_true(Sfx.PARRY != Sfx.BLOCK, "two different sounds")


func test_roll_drink_and_death_have_sounds() -> void:
	await _load(ARENA)
	var p := level.player
	p.machine.change_to(&"Roll")
	await step(1)
	assert_true(_count(Sfx.ROLL) == 1 and _on_sfx_bus(Sfx.ROLL), "rolling whooshes")
	await step(40)
	p.machine.change_to(&"Drink", {"kind": "health"})
	await step(1)
	assert_true(_count(Sfx.DRINK) == 1 and _on_sfx_bus(Sfx.DRINK), "drinking gulps")
	await step(60)
	p.die()
	await step(1)
	assert_true(_count(Sfx.DEATH) == 1 and _on_sfx_bus(Sfx.DEATH), "dying has its own sound")


func test_running_makes_footsteps_and_standing_does_not() -> void:
	await _load(ARENA)
	await step(30)
	assert_true(_count(Sfx.STEP) == 0, "quiet while standing")
	Input.action_press("move_right")
	await step(60)
	Input.action_release("move_right")
	var steps := _count(Sfx.STEP)
	assert_true(steps >= 2 and steps <= 8 and _on_sfx_bus(Sfx.STEP), "a second of running: a few footsteps (%d)" % steps)


func test_collecting_a_pickup_and_finding_a_weapon_have_sounds() -> void:
	await _load(ARENA)
	var p := level.player
	Pickup.spawn(level, p.global_position, Pickup.Kind.SHARD, 1)
	await step(30)  # it falls onto the knight and is collected
	assert_true(_count(Sfx.PICKUP) == 1 and _on_sfx_bus(Sfx.PICKUP), "a pickup chimes (%d)" % _count(Sfx.PICKUP))
	GameState.find_weapon("res://data/weapons/hellfang_scythe.tres")
	await step(1)
	assert_true(_count(Sfx.FOUND) + _ui_count(Sfx.FOUND) == 1, "finding a weapon plays a fanfare (%d + %d)" % [_count(Sfx.FOUND), _ui_count(Sfx.FOUND)])
	assert_true(Sfx.FOUND != Sfx.PICKUP, "two different sounds")


func test_menus_click_when_you_move_and_press() -> void:
	FileAccess.open(GameState.save_path, FileAccess.WRITE).store_string("{}")  # a save: the menu has Continue + New Game
	title = load(TITLE).instantiate()
	tree.root.add_child(title)
	await step(3)
	assert_true(_ui_count(Sfx.MENU_MOVE) == 0, "opening the menu is silent")
	title.new_game_button.grab_focus()
	await step(2)
	assert_true(_ui_count(Sfx.MENU_MOVE) == 1, "moving to another button ticks (%d)" % _ui_count(Sfx.MENU_MOVE))
	title.new_game_button.pressed.emit()
	await step(1)
	assert_true(_ui_count(Sfx.MENU_SELECT) == 1, "pressing a button clicks (%d)" % _ui_count(Sfx.MENU_SELECT))
	assert_true(Sfx.MENU_MOVE != Sfx.MENU_SELECT, "two different sounds")


# ---------- Review fixes ----------

func test_boss_music_beats_the_village_zone() -> void:
	await _load(CEMETERY)
	var cat: Boss = level.get_node("Hellcat")
	var village: AudioStream = level.get_node("VillageMusic").track
	cat.wake()
	await step(2)
	level.player.global_position = Vector2(4300, -4)
	await step(4)
	assert_true(_now_playing() == level.boss_music, "in the village with the boss alive: still boss music")
	level.player.global_position = Vector2(3400, -4)
	await step(4)
	assert_true(_now_playing() == level.boss_music, "back out: still boss music")
	level.player.global_position = Vector2(4300, -4)
	await step(4)
	cat.hurtbox.receive_hit(make_hit(level, 100000.0, cat.global_position + Vector2(-20, -20)))
	await step(3)
	assert_true(_now_playing() == village, "boss dies while you stand in the village: village music")


func test_loading_at_the_village_shrine_starts_with_village_music() -> void:
	GameState.shrine_id = "hollowmere"
	await _load(CEMETERY)
	var music := Music.current(tree.root)
	assert_true(_now_playing() == level.get_node("VillageMusic").track, "village track from the first moment")
	await _load(CEMETERY)  # resting: a fresh copy of the level
	assert_true(Music.current(tree.root) == music and _now_playing() == level.get_node("VillageMusic").track, "still the village track, not restarted")
	assert_true(tree.root.get_children().filter(func(n): return n.name.begins_with("OldTrackFading")).is_empty(), "no crossfade happened")


func test_a_button_that_leaves_the_tree_still_clicks() -> void:
	var b := Button.new()
	tree.root.add_child(b)
	b.pressed.connect(func(): tree.root.remove_child(b))  # like a page being rebuilt
	Sfx.wire_button(b)
	b.pressed.emit()
	await step(1)
	assert_true(_ui_count(Sfx.MENU_SELECT) == 1, "the click still plays (%d)" % _ui_count(Sfx.MENU_SELECT))
	b.free()
