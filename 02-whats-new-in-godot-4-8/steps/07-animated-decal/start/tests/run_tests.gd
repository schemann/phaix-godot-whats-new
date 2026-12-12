extends SceneTree
## Step 07 (animated decal): the checks of the start and the end project, run headless in the step project:
##   godot --headless --path . -s tests/run_tests.gd
## The dummy renderer of a headless run draws nothing, so this proves the class, the setup, that the paint script runs in _process and calls blit_rect, and where the brush lands; whether the decal really
## animates on screen is shown in the video.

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
	print("ENGINE %s step 07 %s" % [Engine.get_version_info()["string"], side])
	await _run()
	check(finished, "the checks ran to their last line")
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)


func _run() -> void:
	var end := side == "end"
	check(ClassDB.class_exists("DrawableTexture2D") and ClassDB.class_has_method("DrawableTexture2D", "blit_rect") and ClassDB.class_has_method("DrawableTexture2D", "setup"), "DrawableTexture2D exists with setup and blit_rect on this engine")
	var arena: Node3D = load("res://main.tscn").instantiate()
	root.add_child(arena)
	await _frames(2)
	var decal := arena.get_node("Paint") as Decal
	var ball := arena.get_node("Ball") as MeshInstance3D
	print("DECAL size %s cull_mask %d albedo %s ball layers %d" % [decal.size, decal.cull_mask, decal.texture_albedo, ball.layers])
	check(decal.cull_mask & ball.layers == 0, "the decal does not project on the ball (cull_mask %d, ball layers %d)" % [decal.cull_mask, ball.layers])
	check(absf(ball.position.y - 0.4) < 0.001, "the ball rolls on the floor (centre y %.3f, radius 0.4)" % ball.position.y)
	check(decal.get_script() != null if end else decal.get_script() == null, "%s: %s" % [side, "the decal has the paint script" if end else "the decal has no script"])
	if end:
		var canvas: DrawableTexture2D = decal.canvas
		var brush: Texture2D = decal.brush
		check(canvas != null and decal.texture_albedo == canvas, "the decal's texture_albedo is the DrawableTexture2D (%s)" % canvas)
		check(canvas.get_width() == 1024 and canvas.get_height() == 1024, "the canvas is %d x %d" % [canvas.get_width(), canvas.get_height()])
		check(brush is GradientTexture2D, "the brush is the decal's own start texture (%s)" % brush)
		var lo := Vector2(1, 1)
		var hi := Vector2(0, 0)
		var path := []
		for i in 480:
			await process_frame
			var local := decal.to_local(ball.global_position)
			var uv := Vector2(local.x / decal.size.x, local.z / decal.size.z) + Vector2(0.5, 0.5)
			lo = lo.min(uv)
			hi = hi.max(uv)
			if i % 60 == 0:
				path.append(Vector2i(uv * 1024))
		print("BRUSH centres every 60 frames (pixels of the 1024 canvas): %s" % [path])
		print("BRUSH uv range over 480 frames: from %s to %s" % [lo, hi])
		var margin := 36.0 / 1024.0
		check(lo.x - margin >= 0.0 and lo.y - margin >= 0.0 and hi.x + margin <= 1.0 and hi.y + margin <= 1.0, "the brush stays inside the canvas the whole lap")
		check(decal.is_processing() and (decal.get_script() as Script).source_code.contains("canvas.blit_rect("), "the paint script runs every frame (_process) and its source calls canvas.blit_rect")
		var image := canvas.get_image()
		print("CANVAS get_image in this run: %s (a headless run has no renderer, so no pixels; the video shows them)" % [image])
	else:
		check(decal.texture_albedo is GradientTexture2D, "start: the decal's texture is the static GradientTexture2D")
		await _frames(60)
	var before := (arena.get_node("Camera3D") as Camera3D).position
	await _frames(60)
	check((arena.get_node("Camera3D") as Camera3D).position.distance_to(before) > 0.01, "the camera drifts")
	finished = true
