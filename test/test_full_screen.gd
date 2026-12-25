extends TestCase
## Acceptance tests for docs/completed/title-picture-fullscreen-20261225.md: our own loading
## picture and icon, the installable web app's settings, and the title's full-screen button.

const TITLE := "res://scenes/ui/title_screen.tscn"

var title: TitleScreen
var _old_size: Vector2i


## Without a window, tests get a square screen. This gives them the game's own shape.
func before_each() -> void:
	_old_size = tree.root.size
	tree.root.size = Vector2i(960, 540)


func after_each() -> void:
	tree.root.size = _old_size
	TitleScreen.force_offer = ""
	TouchControls.force_touch = false
	if is_instance_valid(title):
		title.queue_free()
	clear_audio()
	await step(1)


func _open(offer: String) -> void:
	TitleScreen.force_offer = offer
	title = load(TITLE).instantiate()
	tree.root.add_child(title)
	await step(3)


func test_the_loading_picture_and_icon_are_our_own() -> void:
	for setting in ["application/boot_splash/image", "application/config/icon"]:
		var path: String = ProjectSettings.get_setting(setting)
		assert_true(path.begins_with("res://assets/ui/") and ResourceLoader.exists(path), "%s is ours (%s)" % [setting, path])


func test_the_web_build_can_be_installed_full_screen_and_sideways() -> void:
	var preset := ConfigFile.new()
	assert_true(preset.load("res://export_presets.cfg") == OK, "there is a web preset")
	var o := func(key: String): return preset.get_value("preset.0.options", key)
	assert_true(o.call("progressive_web_app/enabled") == true, "installable")
	assert_true(o.call("progressive_web_app/display") == 0, "full screen")
	assert_true(o.call("progressive_web_app/orientation") == 1, "sideways")
	assert_true(o.call("variant/thread_support") == false, "no threads")
	assert_true(o.call("progressive_web_app/ensure_cross_origin_isolation_headers") == false, "so no header trick")
	for size in [144, 180, 512]:
		var path: String = o.call("progressive_web_app/icon_%dx%d" % [size, size])
		var picture: Texture2D = load(path)
		assert_true(picture.get_size() == Vector2(size, size), "the %d px icon has that size" % size)


func test_what_each_device_is_offered() -> void:
	# (on the web, the browser can do it, opened from the home screen, touch)
	assert_true(TitleScreen.full_screen_offer(false, false, false, false) == "button", "game window on a computer")
	assert_true(TitleScreen.full_screen_offer(true, true, false, false) == "button", "browser on a computer")
	assert_true(TitleScreen.full_screen_offer(true, true, false, true) == "button", "Android")
	assert_true(TitleScreen.full_screen_offer(true, false, false, true) == "tip", "iPhone")
	assert_true(TitleScreen.full_screen_offer(true, false, false, false) == "none", "a computer whose browser can't")
	for can in [true, false]:
		assert_true(TitleScreen.full_screen_offer(true, can, true, true) == "none", "opened from the home screen")


func test_the_button_shows_only_where_it_works() -> void:
	for offer in ["button", "tip", "none"]:
		await _open(offer)
		assert_true(title.full_screen_button.visible == (offer == "button"), "button for %s" % offer)
		assert_true((title.get_node_or_null("InstallTip") != null) == (offer == "tip"), "tip for %s" % offer)
		title.free()


func test_the_button_says_what_it_will_do() -> void:
	await _open("button")
	title.show_full_screen_state(true)
	await step(3)
	assert_true(title.full_screen_button.text == "Full screen", "it keeps itself right, without waiting for the window to change size")
	title.set_process(false)
	title.show_full_screen_state(false)
	assert_true(title.full_screen_button.text == "Full screen", "off")
	title.show_full_screen_state(true)
	assert_true(title.full_screen_button.text == "Leave full screen", "on")


func test_a_refused_full_screen_says_what_works() -> void:
	await _open("button")
	title.full_screen_button.pressed.emit()  # without a window it never happens, like a pad press in a browser
	await step(60)
	assert_true(title.full_screen_button.text == "Full screen", "a slow computer gets time to switch")
	await step(75)
	assert_true(title.full_screen_button.text == "Use Enter or click", "the way that works (%s)" % title.full_screen_button.text)
	title.set_process(false)
	title.show_full_screen_state(true)
	title.show_full_screen_state(false)
	assert_true(title.full_screen_button.text == "Full screen", "forgotten once it worked")


func test_leaving_full_screen_quickly_is_not_a_refusal() -> void:
	await _open("button")
	title.full_screen_button.pressed.emit()
	title.show_full_screen_state(true)  # it worked...
	await step(130)  # ...and Esc left it before we looked
	assert_true(title.full_screen_button.text == "Full screen", "no complaint (%s)" % title.full_screen_button.text)


func test_everything_on_the_title_fits_together() -> void:
	GameState.save()  # Continue is there too: the longest menu
	for touch in [false, true]:
		for offer in ["button", "tip"]:
			TouchControls.force_touch = touch
			await _open(offer)
			assert_true(tree.root.get_visible_rect().size == Vector2(480, 270), "a computer's screen shape")
			assert_true(title.continue_button.visible, "with a save, the longest menu")
			var menu := title.menu.get_global_rect()
			var controls: Rect2 = title.get_node("Controls").get_global_rect()
			assert_true(not menu.intersects(controls), "menu %s clear of the controls %s (touch %s, %s)" % [menu, controls, touch, offer])
			var tip: Control = title.get_node_or_null("InstallTip")
			if tip:
				assert_true(not tip.get_global_rect().intersects(menu) and not tip.get_global_rect().intersects(controls), "the tip has its own place")
				assert_true(tree.root.get_visible_rect().encloses(tip.get_global_rect()), "on the screen")
			title.free()
