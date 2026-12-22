extends SceneTree
## Minimal test runner. Finds every res://test/test_*.gd file and runs each
## method whose name starts with "test_". Exit code 1 if anything fails.
##
## Run from the project folder:
##   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --fixed-fps 60 -s res://test/run_tests.gd
## Only some files: put TEST_ONLY=<part of the file name> in front.
## (--fixed-fps 60 makes every physics step exactly 1/60 s, so results are repeatable.)


const TEST_SAVE := "user://test_save.json"


## Catches script errors (e.g. reading a missing key). Without it, a test that
## crashes halfway just stops — and would count as passed.
class ErrorCatcher extends Logger:
	var errors: Array[String] = []
	var _lock := Mutex.new()  # Godot may report errors from other threads

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_SCRIPT:
			return  # push_error() warnings that tests trigger on purpose are fine
		_lock.lock()
		var text := rationale if rationale != "" else code
		errors.append("script error: %s (%s:%d in %s)" % [text, file.get_file(), line, function])
		_lock.unlock()

	func take() -> Array[String]:
		_lock.lock()
		var out := errors.duplicate()
		errors.clear()
		_lock.unlock()
		return out


var catcher := ErrorCatcher.new()


func _initialize() -> void:
	OS.add_logger(catcher)
	_run.call_deferred()


func _run() -> void:
	var passed := 0
	var failed := 0
	for file in DirAccess.get_files_at("res://test"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if OS.get_environment("TEST_ONLY") != "" and not file.contains(OS.get_environment("TEST_ONLY")):
			continue  # TEST_ONLY=platforms runs just test_platforms.gd
		var script: GDScript = load("res://test/" + file)
		for method in script.get_script_method_list():
			var m: String = method.name
			if not m.begins_with("test_"):
				continue
			# Every test starts from a fresh game and saves to its own file, never your real save.
			var game_state := root.get_node("GameState")
			game_state.save_path = TEST_SAVE
			game_state.delete_save()
			Engine.time_scale = 1.0  # a hit-stop from the last test must not leak into this one
			catcher.take()  # forget anything from before this test
			var t: TestCase = script.new()
			t.tree = self
			await t.before_each()
			await t.call(m)
			await t.after_each()
			t.failures.append_array(catcher.take())
			if t.failures.is_empty():
				passed += 1
				print("  ok    %s :: %s" % [file, m])
			else:
				failed += 1
				print("  FAIL  %s :: %s" % [file, m])
				for f in t.failures:
					print("          - " + f)
	print("\n%d passed, %d failed" % [passed, failed])
	if passed + failed == 0:
		print("No tests ran: does TEST_ONLY match a test file name?")
	quit(1 if failed > 0 or passed == 0 else 0)
