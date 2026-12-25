extends TestCase
## Acceptance tests for docs/completed/art-direction-20261222.md: the grade layer,
## the "corner frame" HUD, and enemies redrawn in our own style.

const ARENA := "res://scenes/levels/arena.tscn"
const CEMETERY := "res://scenes/levels/cemetery.tscn"
const OURS := "res://assets/sprites/enemies/"
## Scene -> animation -> [frames, frame width, frame height]. Same numbers as the old art
## (some scenes pad their frames to one shared size; that padding is kept).
const REDRAWN := {
	"res://scenes/enemies/skeleton.tscn": {"walk": [8, 44, 52], "rise": [6, 44, 52]},
	"res://scenes/enemies/ghost.tscn": {"float": [4, 37, 65]},
	"res://scenes/bosses/hellcat.tscn": {"run": [4, 96, 53]},
	"res://scenes/enemies/dark_ghost.tscn": {"idle": [7, 64, 80], "vanish": [7, 64, 80], "appear": [6, 64, 80], "shriek": [4, 64, 80]},
	"res://scenes/enemies/fire_skull.tscn": {"burn": [8, 96, 112], "stunned": [4, 96, 112]},
	"res://scenes/enemies/hell_beast.tscn": {"idle": [6, 74, 160], "breath": [4, 74, 160], "death": [6, 74, 160]},
	"res://scenes/enemies/hell_hound.tscn": {"idle": [6, 68, 52], "walk": [12, 68, 52], "run": [5, 68, 52], "jump": [6, 68, 52]},
}

var level: Level


func before_each() -> void:
	carry_all_weapons()
	GameState.set_flag("intro_seen")


func after_each() -> void:
	TouchControls.force_touch = false
	if is_instance_valid(level):
		level.queue_free()
	clear_audio()
	await step(1)


func _load(path: String) -> void:
	level = load(path).instantiate()
	tree.root.add_child(level)
	await step(3)


func _screen() -> Vector2:
	return level.get_viewport().get_visible_rect().size


# ---------- 1. Grade ----------

func test_every_level_has_the_grade_under_the_hud() -> void:
	for path in [ARENA, CEMETERY]:
		await _load(path)
		var atmosphere := level.get_node_or_null("Atmosphere") as CanvasLayer
		assert_true(atmosphere != null, "%s has an Atmosphere layer" % path)
		if atmosphere:
			assert_true(atmosphere.layer < level.hud.layer, "it is drawn under the HUD")
			var shaded := atmosphere.get_children().filter(func(n): return n is ColorRect and n.material is ShaderMaterial)
			assert_true(shaded.size() == 1, "one full-screen shader rectangle")
			if shaded.size() == 1:
				assert_true(shaded[0].get_global_rect().size.x >= _screen().x and shaded[0].get_global_rect().size.y >= _screen().y, "it covers the screen")
		var fog := level.get_node_or_null("Fog")
		assert_true(fog != null, "%s has ground fog" % path)
		if fog:
			assert_true(fog.z_index > level.ground.z_index and fog.z_index < level.player.z_index, "fog is drawn over the ground but behind the knight")
			for child in level.get_children():
				if child is Enemy or child is Npc or child is Pickup:
					assert_true(fog.z_index < child.z_index, "and behind %s" % child.name)
				elif child is BreakableWall or child is OneWayPlatform or child is Shrine or child is Ladder or child is Treasure:
					assert_true(fog.z_index > child.z_index, "and over %s (a secret wall must not stand out)" % child.name)
		level.free()


# ---------- 2. Money ----------

func test_money_is_icons_and_numbers_top_right() -> void:
	await _load(ARENA)
	GameState.ashes = 1240
	GameState.shards = 3
	GameState.rare_shards = 2
	GameState.sapphires = {"health": 1, "mana": 4}
	GameState.changed.emit()
	await step(1)
	var hud := level.hud
	var want := {"ashes": "1240", "shards": "3", "rare": "2", "red": "1", "blue": "4"}
	for kind in want:
		var label: Label = hud.wallet.get(kind)
		assert_true(label != null and label.text == want[kind], "%s shows %s (%s)" % [kind, want[kind], label.text if label else "missing"])
		if label:
			var at := label.get_global_rect().get_center()
			assert_true(at.x > _screen().x / 2 and at.y < _screen().y / 2, "%s is top-right (%s)" % [kind, at])
	var texts := hud.find_children("*", "Label", true, false).map(func(l): return l.text)
	assert_true(not texts.any(func(t): return "Ashes" in t or "Shards" in t), "the old text line is gone")


# ---------- 3. Weapon slot and potions ----------

func test_weapon_slot_shows_the_weapon_in_hand() -> void:
	await _load(ARENA)
	var hud := level.hud
	var arsenal: Arsenal = level.player.arsenal
	assert_true(hud.weapon_icon.texture == arsenal.current().sprite, "the slot shows the weapon's picture")
	assert_true(hud.weapon_label.text == "%s +%d" % [arsenal.current().display_name, arsenal.level_of(arsenal.current())], "and its name and level (%s)" % hud.weapon_label.text)
	var before: Texture2D = hud.weapon_icon.texture
	arsenal.switch_next()
	await step(1)
	assert_true(hud.weapon_icon.texture == arsenal.current().sprite and hud.weapon_icon.texture != before, "switching changes the picture")
	for node in [hud.weapon_icon, hud.weapon_label, hud.potion_icons.health, hud.potion_labels.mana]:
		var at: Vector2 = node.get_global_rect().get_center()
		assert_true(at.x < _screen().x / 2 and at.y > _screen().y / 2, "%s is bottom-left (%s)" % [node.name, at])


# ---------- 4. Boss bar ----------

func test_boss_bar_stays_centred_when_the_screen_changes() -> void:
	await _load(ARENA)
	var hud := level.hud
	hud.boss_box.show()
	await step(1)
	var mid := hud.boss_bar.get_global_rect().get_center().x
	assert_near(mid, _screen().x / 2, 1.0, "centred")
	var window := level.get_window()
	var old_size := window.content_scale_size
	window.content_scale_size = Vector2i(640, 270)  # a wider screen
	await step(2)
	assert_near(hud.boss_bar.get_global_rect().get_center().x, _screen().x / 2, 1.0, "still centred on a wider screen (screen %s)" % _screen())
	assert_true(_screen().x != old_size.x, "(the screen did change)")
	window.content_scale_size = old_size
	await step(1)


# ---------- 5. Enemies ----------

func test_enemies_use_our_redrawn_art_with_the_old_frame_layout() -> void:
	for path in REDRAWN:
		var enemy: Node = load(path).instantiate()
		var frames: SpriteFrames = enemy.find_children("*", "AnimatedSprite2D", true, false)[0].sprite_frames
		for anim in REDRAWN[path]:
			var want: Array = REDRAWN[path][anim]
			var where := "%s %s" % [path.get_file(), anim]
			assert_true(frames.has_animation(anim) and frames.get_frame_count(anim) == want[0], "%s keeps %d frames" % [where, want[0]])
			for i in frames.get_frame_count(anim) if frames.has_animation(anim) else 0:
				var t := frames.get_frame_texture(anim, i)
				var ok: bool = t is AtlasTexture and t.atlas != null and t.atlas.resource_path.begins_with(OURS)
				assert_true(ok, "%s frame %d is our art" % [where, i])
				assert_true(t.get_width() == want[1] and t.get_height() == want[2], "%s frame %d is %d x %d (%d x %d)" % [where, i, want[1], want[2], t.get_width(), t.get_height()])
		enemy.free()


# ---------- Review fixes ----------

func test_on_a_touch_screen_the_hud_keeps_clear_of_thumbs_and_buttons() -> void:
	TouchControls.force_touch = true
	await _load(ARENA)
	TouchControls.force_touch = false
	var hud := level.hud
	var slot: Vector2 = hud.weapon_icon.get_global_rect().get_center()
	assert_true(slot.x < _screen().x / 2 and slot.y < _screen().y / 2, "weapon slot is top-left, under the bars (%s)" % slot)
	var controls: TouchControls = level.get_children().filter(func(c): return c is TouchControls)[0]
	var map_left: float = controls.button_centre("open_map").x - controls.button_radius("open_map")
	assert_true(slot.y > hud.focus_bar.get_global_rect().end.y, "below the last bar")
	for kind in hud.wallet:
		var right: float = hud.wallet[kind].get_global_rect().end.x
		assert_true(right <= map_left, "%s ends left of the map button (%.0f, %.0f)" % [kind, right, map_left])
		assert_true(hud.wallet[kind].get_global_rect().position.x > hud.health_bar.get_global_rect().end.x, "%s is right of the bars" % kind)
