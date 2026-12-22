extends TestCase
## Acceptance tests for docs/completed/hidden-rooms-20261223.md: a secret room looks like solid
## ground (a SecretCover hides it) until its wall is broken or the knight steps inside.
## (Only the Orchestrator changes this file, with the plan.)

const CEMETERY := "res://scenes/levels/cemetery.tscn"
## [cover, wall, treasures inside]
const ROOMS := [
	["CoverGraveAlcove", "WallGraveAlcove", ["TreasureGraveAlcove"]],
	["CoverHillCrypt", "WallHillCrypt", ["TreasureHillCrypt"]],
	["CoverVillageAttic", "WallVillageAttic", ["TreasureAtticRed", "TreasureAtticBlue"]],
]

var level: Level


func before_each() -> void:
	GameState.set_flag("intro_seen")


func after_each() -> void:
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(1)


func _load() -> void:
	level = load(CEMETERY).instantiate()
	tree.root.add_child(level)
	await step(3)
	level.player.hurtbox.invincible = true


func _break(wall: BreakableWall) -> void:
	for i in wall.hits_to_break:
		var hit := make_hit(level.player, 10.0, wall.global_position)
		hit.owner = level.player  # only the knight's hits count
		wall.get_node("Hurtbox").receive_hit(hit)
		await step(1)


func test_every_secret_room_is_covered() -> void:
	await _load()
	for room in ROOMS:
		var cover := level.get_node_or_null(room[0]) as SecretCover
		assert_true(cover != null, "%s is there" % room[0])
		if cover == null:
			continue
		var wall: BreakableWall = level.get_node(room[1])
		assert_true(cover.wall == wall, "%s watches %s" % [room[0], room[1]])
		assert_true(cover.visible and cover.modulate.a >= 1.0, "%s is drawn, not see-through" % room[0])
		var box := Rect2(cover.global_position, cover.size)
		for t in room[2]:
			var treasure: Node2D = level.get_node(t)
			assert_true(box.grow(-4.0).has_point(treasure.global_position), "%s lies inside %s" % [t, room[0]])
		# A treasure shows as a glowing pickup, drawn in front of everything: it must be hidden.
		var inside := 0
		for p in _pickups(level):
			if box.has_point(p.global_position):
				inside += 1
				assert_true(not p.visible, "a pickup in %s is hidden" % room[0])
		assert_true(inside == room[2].size(), "%s holds %d pickups (%d)" % [room[0], room[2].size(), inside])
		# It starts where the wall ends, so wall and cover make one unbroken face.
		var wall_box := Rect2(wall.global_position, Vector2(wall.size_tiles * 16))
		assert_true(box.grow(1.0).intersects(wall_box), "%s touches its wall" % room[0])


func test_breaking_the_wall_shows_the_room() -> void:
	await _load()
	for room in ROOMS:
		var cover := level.get_node_or_null(room[0]) as SecretCover
		assert_true(cover != null, "%s is there" % room[0])
		if cover == null:
			continue
		var box := Rect2(cover.global_position, cover.size)
		await _break(level.get_node(room[1]))
		await step(90)
		assert_true(not is_instance_valid(cover), "%s is gone once the wall is down" % room[0])
		for p in _pickups(level):
			if box.has_point(p.global_position):
				assert_true(p.visible, "and its treasure shows again")


func test_an_opened_room_stays_shown_on_a_later_visit() -> void:
	GameState.set_flag("wall:hill_crypt")
	await _load()
	assert_true(level.get_node_or_null("CoverHillCrypt") == null, "no cover over a room opened before")
	assert_true(level.get_node_or_null("CoverGraveAlcove") != null, "the others are still covered")


func test_stepping_inside_shows_the_room() -> void:
	await _load()
	var cover := level.get_node_or_null("CoverHillCrypt") as SecretCover
	assert_true(cover != null, "the crypt is covered")
	if cover == null:
		return
	# On the ladder below the room: only the knight's head is inside yet.
	level.player.global_position = Vector2(2160, cover.global_position.y + cover.size.y + 30.0)
	level.player.velocity = Vector2.ZERO
	await step(2)
	assert_true(cover._lifting, "the cover starts to lift as soon as the head is inside")
	level.player.global_position = level.get_node("TreasureHillCrypt").global_position
	await step(90)
	assert_true(not is_instance_valid(cover), "the cover lifts when the knight is inside")
	assert_true(is_instance_valid(level.get_node_or_null("WallHillCrypt")), "the wall itself still stands")
