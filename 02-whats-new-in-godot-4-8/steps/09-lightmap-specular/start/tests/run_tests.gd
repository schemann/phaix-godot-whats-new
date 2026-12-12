extends SceneTree
## Step 09 (lightmap specular): the checks of the start and the end project, run headless in the step project:
##   godot --headless --path . -s tests/run_tests.gd
## The bake room.lmbake is binary and the same in both projects (its md5 is printed); a headless run draws nothing, the video shows the look.

var failures := 0
var side := "start" ## this project's side of the step: the start and the end project each hold their own copy
var finished := false ## set by the last line of _run: a script error that ends _run early must not read as RESULT OK
const END_SPECULAR := 3.0


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	Engine.max_fps = 60 ## a headless run has no frame cap: 60 frames a second, so a frame count is the time the scene plays (the scene scripts move by delta)
	print("ENGINE %s step 09 %s" % [Engine.get_version_info()["string"], side])
	await _run()
	check(finished, "the checks ran to their last line")
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)


func _run() -> void:
	var end := side == "end"
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "forward_plus", "the renderer is Forward+")
	var room: Node3D = load("res://main.tscn").instantiate()
	root.add_child(room)
	await _frames(2)
	var gi := room.get_node("LightmapGI") as LightmapGI
	print("LIGHTMAPGI directional=%s specular_intensity=%s quality=%d texel_scale=%s bounces=%d use_denoiser=%s environment_mode=%d" % [gi.directional, gi.specular_intensity, gi.quality, gi.texel_scale, gi.bounces, gi.use_denoiser, gi.environment_mode])
	check(gi.directional, "directional is on (specular_intensity works only with it)")
	var want := END_SPECULAR if end else 0.0
	check(is_equal_approx(gi.specular_intensity, want), "specular_intensity is %s" % want)
	check(gi.light_data != null and gi.light_data.resource_path == "res://room.lmbake", "light_data is the bake res://room.lmbake")
	print("BAKE room.lmbake %d bytes md5 %s; room.exr %d bytes md5 %s; room.exr.import md5 %s" % [FileAccess.get_file_as_bytes("res://room.lmbake").size(), FileAccess.get_md5("res://room.lmbake"),
		FileAccess.get_file_as_bytes("res://room.exr").size(), FileAccess.get_md5("res://room.exr"), FileAccess.get_md5("res://room.exr.import")])
	var layers := (gi.light_data.light_texture as TextureLayered)
	print("BAKE light_texture %s %d x %d, %d layers" % [layers.get_class(), layers.get_width(), layers.get_height(), layers.get_layers()])
	var users := 0
	var missing := 0
	for i in gi.light_data.get_user_count():
		users += 1
		if gi.get_node_or_null(gi.light_data.get_user_path(i)) == null:
			missing += 1
	print("BAKE users %d of which not found in the scene %d" % [users, missing])
	check(users > 0 and missing == 0, "every mesh of the bake is in the scene (%d users)" % users)
	var lights := room.find_children("*", "Light3D", true, false)
	var dynamic := 0
	for l in lights:
		var light := l as Light3D
		if light.light_bake_mode != Light3D.BAKE_STATIC or light.editor_only:
			dynamic += 1
	check(lights.size() == 2 and dynamic == 0, "%d lights, all with light_bake_mode Static (baked only), none editor_only" % lights.size())
	var gloss := 0
	for m in room.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := m as MeshInstance3D
		var material := mesh_instance.get_surface_override_material(0) as StandardMaterial3D
		if mesh_instance.name.begins_with("Lamp"):
			continue
		check(mesh_instance.gi_mode == GeometryInstance3D.GI_MODE_STATIC and (mesh_instance.mesh as PrimitiveMesh).add_uv2, "%s: gi_mode Static and Add UV2" % mesh_instance.name)
		if material.roughness <= 0.31:
			gloss += 1
	check(gloss >= 4, "%d glossy surfaces (roughness 0.3 or lower)" % gloss)
	for n in ["Sphere", "Capsule", "Cube"]:
		var obj := room.get_node(n) as MeshInstance3D
		var bottom := obj.position.y + obj.mesh.get_aabb().position.y
		check(absf(bottom) < 0.001, "%s stands on the floor (lowest point y %.3f)" % [n, bottom])
	var cam := room.get_node("Camera3D") as Camera3D
	var before := cam.position
	await _frames(120)
	check(cam.position.distance_to(before) > 0.05, "the camera drifts (%.2f m in 120 frames)" % cam.position.distance_to(before))
	finished = true
