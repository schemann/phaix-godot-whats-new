extends SceneTree
## Step 04, a string used as a comment: the checks of the start and the end project.
##   godot --headless --path . -s tests/run_tests.gd
## The warning is shown by the editor, not printed by a headless run or readable by a script: open the start project in Godot 4.8 and the script editor
## shows it for line 12 of health.gd (Godot 4.7 shows none). Here: the setting, the source of the script and that the script still runs.

var failures := 0
var side := "start" ## this project's side of the step: the start and the end project each hold their own copy


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	Engine.max_fps = 60 ## a headless run has no frame cap: 60 frames a second, so a frame count is the time the scene plays (the scene scripts move by delta)
	print("ENGINE %s step 04 %s" % [Engine.get_version_info()["string"], side])
	var end := side == "end"
	var source := FileAccess.get_file_as_string("res://health.gd")
	check(source.contains("\"\"\"Heals the player.\"\"\"") != end, "health.gd %s the string \"\"\"Heals the player.\"\"\"" % ("lacks" if end else "holds"))
	check(source.contains("# Heals the player.") == end, "health.gd %s the comment # Heals the player." % ("holds" if end else "lacks"))
	var in_function := false
	var lines := source.split("\n")
	var string_lines := 0
	for line in lines:
		if line.begins_with("func "):
			in_function = true
		if in_function and line.strip_edges().begins_with("\""):
			string_lines += 1
	check(string_lines == (0 if end else 1), "string literals standing alone in a function body: %d" % string_lines)
	check(ProjectSettings.get_setting("debug/gdscript/warnings/enable") == true, "debug/gdscript/warnings/enable is on (its default)")
	check(ProjectSettings.get_setting("debug/gdscript/warnings/standalone_expression") == 1, "debug/gdscript/warnings/standalone_expression is 1, Warn (its default)")
	var script: GDScript = load("res://health.gd")
	check(script != null and script.can_instantiate(), "health.gd compiles and can be instantiated (a warning is no error)")
	var scene: Label = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(scene.health == 4, "the scene runs: health 3 healed by 1 is %d" % scene.health)
	check(scene.text == "Health: 4", "the label reads \"%s\"" % scene.text)
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)
