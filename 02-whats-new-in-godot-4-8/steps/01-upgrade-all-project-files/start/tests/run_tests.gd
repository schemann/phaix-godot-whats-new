extends SceneTree
## Step 01, Upgrade All Project Files: the checks of the start (made by 4.7.2) and the end (after RC 1's upgrade tool) project.
##   godot --headless --path . -s tests/run_tests.gd
## The two sides differ by what the tool wrote; here: the project's own file says the version it was last saved by, both scenes load,
## the material is its own file, the script is typed and has its .uid, and the setting the tool touches is false in both.

var failures := 0
var side := "start" ## this project's side of the step: the start and the end project each hold their own copy


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	Engine.max_fps = 60 ## a headless run has no frame cap: 60 frames a second, so a frame count is the time the scene plays (the scene scripts move by delta)
	print("ENGINE %s step 01 %s" % [Engine.get_version_info()["string"], side])
	var end := side == "end"
	var project_text := FileAccess.get_file_as_string("res://project.godot")
	var features: PackedStringArray = ProjectSettings.get_setting("application/config/features")
	print("FEATURES %s" % [features])
	check(features.has("4.8") == end and features.has("4.7") != end, "config/features says %s" % ("4.8" if end else "4.7"))
	check(project_text.contains("config/name=\"What's New 01 - Upgrade All Project Files\""), "the project name is the same on both sides")
	check(ProjectSettings.get_setting("animation/compatibility/default_parent_skeleton_in_mesh_instance_3d") == false, "animation/compatibility/default_parent_skeleton_in_mesh_instance_3d is false")
	check(not project_text.contains("default_parent_skeleton_in_mesh_instance_3d"), "project.godot does not store that setting (false is its default)")
	for f in ["res://room_2d.tscn", "res://room_3d.tscn", "res://crate_material.tres", "res://knight.gd", "res://knight.gd.uid", "res://art/knight_m_idle_anim_f0.png", "res://art/knight_m_idle_anim_f0.png.import"]:
		check(FileAccess.file_exists(f), "%s exists" % f)
	var room_2d: Node2D = load("res://room_2d.tscn").instantiate()
	root.add_child(room_2d)
	var knight: Sprite2D = room_2d.get_node("Knight")
	check(knight.texture != null and knight.get_script() != null and knight.scale == Vector2(8, 8), "room_2d.tscn: the Sprite2D holds the frame, scale 8 and knight.gd")
	var room_3d: Node3D = load("res://room_3d.tscn").instantiate()
	root.add_child(room_3d)
	var crate: MeshInstance3D = room_3d.get_node("Crate")
	var material := (crate.mesh as BoxMesh).material
	check(crate.mesh is BoxMesh and material is StandardMaterial3D, "room_3d.tscn: the MeshInstance3D has a BoxMesh with a StandardMaterial3D")
	check(material.resource_path == "res://crate_material.tres", "the material is its own file: %s" % material.resource_path)
	for f in ["res://room_2d.tscn", "res://room_3d.tscn", "res://crate_material.tres"]:
		var head := FileAccess.get_file_as_string(f).split("\n")[0]
		print("HEADER %s: %s" % [f, head])
	await process_frame
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)
