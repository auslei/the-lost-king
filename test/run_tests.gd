extends SceneTree
## Minimal test runner. Finds every res://test/test_*.gd file and runs each
## method whose name starts with "test_". Exit code 1 if anything fails.
##
## Run from the project folder:
##   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --fixed-fps 60 -s res://test/run_tests.gd
## (--fixed-fps 60 makes every physics step exactly 1/60 s, so results are repeatable.)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var passed := 0
	var failed := 0
	for file in DirAccess.get_files_at("res://test"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script: GDScript = load("res://test/" + file)
		for method in script.get_script_method_list():
			var m: String = method.name
			if not m.begins_with("test_"):
				continue
			var t: TestCase = script.new()
			t.tree = self
			await t.before_each()
			await t.call(m)
			await t.after_each()
			if t.failures.is_empty():
				passed += 1
				print("  ok    %s :: %s" % [file, m])
			else:
				failed += 1
				print("  FAIL  %s :: %s" % [file, m])
				for f in t.failures:
					print("          - " + f)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
