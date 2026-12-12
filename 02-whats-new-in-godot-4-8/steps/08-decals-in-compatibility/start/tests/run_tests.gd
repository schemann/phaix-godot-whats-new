extends SceneTree
## Step 08 (decals in Compatibility): the checks of the start and the end project, run headless in the step project:
##   godot --headless --path . -s tests/run_tests.gd
## A headless run draws nothing; the video shows the look.

var failures := 0
var side := "start" ## this project's side of the step: the start and the end project each hold their own copy
var finished := false ## set by the last line of _run: a script error that ends _run early must not read as RESULT OK


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	Engine.max_fps = 60 ## a headless run has no frame cap: 60 frames a second, so a frame count is the time the scene plays (the scene scripts move by delta)
	print("ENGINE %s step 08 %s" % [Engine.get_version_info()["string"], side])
	await _run()
	check(finished, "the checks ran to their last line")
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)


func _run() -> void:
	var compat := side == "end"
	var method := str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	var mobile := str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile", "<not set>"))
	print("RENDERER rendering_method=%s rendering_method.mobile=%s features=%s" % [method, mobile, ProjectSettings.get_setting("application/config/features")])
	check(method == ("gl_compatibility" if compat else "forward_plus"), "rendering_method is %s" % ("gl_compatibility" if compat else "forward_plus"))
	check(mobile == ("gl_compatibility" if compat else "mobile"), "rendering_method.mobile is %s (the project sets it only in the end; the engine's default for the override is mobile)" % mobile)
	var usage := -1
	for p in ProjectSettings.get_property_list():
		if p["name"] == "rendering/limits/opengl/max_decals":
			usage = p["usage"]
	var max_decals := int(ProjectSettings.get_setting("rendering/limits/opengl/max_decals"))
	print("SETTING rendering/limits/opengl/max_decals value=%d restart_if_changed=%s" % [max_decals, (usage & PROPERTY_USAGE_RESTART_IF_CHANGED) != 0])
	check(max_decals == 64 and usage >= 0 and (usage & PROPERTY_USAGE_RESTART_IF_CHANGED) != 0, "max_decals is 64 and changing it needs a restart")
	var yard: Node3D = load("res://main.tscn").instantiate()
	root.add_child(yard)
	await _frames(2)
	var decals := yard.find_children("*", "Decal", true, false)
	check(decals.size() == 3, "%d decals in the scene (limit per surface in Compatibility: 8, per frame: max_decals)" % decals.size())
	var floor_box := (yard.get_node("Floor") as MeshInstance3D).get_aabb()
	var on_floor := 0
	for d in decals:
		var decal := d as Decal
		var box := AABB(decal.global_position - decal.size / 2.0, decal.size)
		if box.intersects(floor_box):
			on_floor += 1
		check(decal.texture_albedo != null, "%s has an albedo texture" % decal.name)
	check(on_floor <= 8, "%d decals reach the floor (the Compatibility limit per surface is 8)" % on_floor)
	var cam := yard.get_node("Camera3D") as Camera3D
	var before := cam.position
	await _frames(120)
	check(cam.position.distance_to(before) > 0.05, "the camera drifts (%.2f m in 120 frames)" % cam.position.distance_to(before))
	var box := yard.get_node("Box") as MeshInstance3D
	check(absf(box.position.y - 0.8) < 0.001, "the box stands on the floor (centre y %.2f, half height 0.8)" % box.position.y)
	print("CURRENT rendering method of this run: %s" % RenderingServer.get_current_rendering_method())
	finished = true
