extends SceneTree
## Step 03, Rename Symbol: the checks of the start and the end project.
##   godot --headless --path . -s tests/run_tests.gd
## The end project is the files as Rename Symbol leaves them: the old method name is apply_damage in player.gd and in the direct call of hud.gd;
## the signal connection of main.tscn and the string call of hud.gd keep the old name. On the end side the two stale calls print an error and
## health stays where it was.
## This file spells the old name only as OLD, built from two parts, so Rename Symbol on F2 in this project finds the three matches of player.gd and
## hud.gd and nothing here.

const OLD := "take" + "_damage" ## the method name before the rename

var failures := 0
var side := "start" ## this project's side of the step: the start and the end project each hold their own copy


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	Engine.max_fps = 60 ## a headless run has no frame cap: 60 frames a second, so a frame count is the time the scene plays (the scene scripts move by delta)
	print("ENGINE %s step 03 %s" % [Engine.get_version_info()["string"], side])
	var end := side == "end"
	var hud_source := FileAccess.get_file_as_string("res://hud.gd")
	var player_source := FileAccess.get_file_as_string("res://player.gd")
	var scene_source := FileAccess.get_file_as_string("res://main.tscn")
	check(player_source.contains("func apply_damage(") == end and player_source.contains("func %s(" % OLD) != end, "player.gd defines %s" % ("apply_damage" if end else OLD))
	check(hud_source.contains("player.apply_damage(1)") == end and hud_source.contains("player.%s(1)" % OLD) != end, "hud.gd calls player.%s(1)" % ("apply_damage" if end else OLD))
	check(hud_source.contains("player.call(\"%s\", 1)" % OLD), "hud.gd still holds the string call(\"%s\", 1) (a string is no symbol)" % OLD)
	check(scene_source.contains("method=\"%s\"" % OLD) and not scene_source.contains("apply_damage"), "main.tscn still connects Hit3 to the method \"%s\" (a scene file is no GDScript file)" % OLD)
	if end:
		# Expected in the end project: Rename Symbol changes the scripts, not the connection in main.tscn, so Godot logs
		# "ERROR: Cannot connect to 'pressed': the provided callable is not valid: 'Node(Player)::<old name>'." when it imports the project and when
		# the scene loads. That error is the point of this step, not a broken project; the checks below prove what it means for the buttons.
		print("EXPECTED the next ERROR line, Cannot connect to 'pressed' ... %s: the connection in main.tscn still names %s after Rename Symbol" % [OLD, OLD])
	var hud: Control = load("res://main.tscn").instantiate()
	root.add_child(hud)
	await _frames(3)
	var player: Node = hud.get_node("Player")
	check(player.has_method("apply_damage") == end and player.has_method(OLD) != end, "the Player node has the method %s" % ("apply_damage" if end else OLD))
	var label: Label = hud.get_node("Health")
	check(label.text == "Health: 10", "the label reads \"%s\"" % label.text)
	print("PRESS Hit1 (direct call from hud.gd)")
	hud.get_node("Hit1").pressed.emit()
	await _frames(2)
	check(player.health == 9, "Hit 1: health %d (a direct call follows the rename)" % player.health)
	print("PRESS Hit3 (the connection in main.tscn, method \"%s\", binds [3])" % OLD)
	hud.get_node("Hit3").pressed.emit()
	await _frames(2)
	check(player.health == (9 if end else 6), "Hit 3: health %d (%s)" % [player.health, "the connection points at a method that is gone" if end else "the connection works"])
	if end:
		# Pressing Poison here would print the SCRIPT ERROR the video shows (call() names a method that is gone), and a check run logs no script error:
		# the check reads the same fact without the call.
		check(not player.has_method(OLD) and hud_source.contains("player.call(\"%s\", 1)" % OLD), "Poison: the string call names %s, a method the Player no longer has" % OLD)
	else:
		var before: int = player.health
		print("PRESS Poison (the string call from hud.gd)")
		hud.get_node("Poison").pressed.emit()
		await _frames(2)
		check(player.health == before - 1, "Poison: health %d (the string call works)" % player.health)
	check(label.text == "Health: %d" % player.health, "the label follows: \"%s\"" % label.text)
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)
