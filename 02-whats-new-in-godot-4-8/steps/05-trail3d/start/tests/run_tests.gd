extends SceneTree
## Step 05 (Trail3D): the checks of the start and the end project, run headless in the step project:
##   godot --headless --path . -s tests/run_tests.gd
## Each line is a fact the video states; a failed check prints FAIL and the run exits 1.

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
	print("ENGINE %s step 05 %s" % [Engine.get_version_info()["string"], side])
	await _run()
	check(finished, "the checks ran to their last line")
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)


## True when the Inspector draws the property (the usage has PROPERTY_USAGE_EDITOR; _validate_property of Trail3D clears the usage of the hidden ones).
func _shown(obj: Object, property: String) -> bool:
	for p in obj.get_property_list():
		if p["name"] == property:
			return (p["usage"] & PROPERTY_USAGE_EDITOR) != 0
	return false


func _run() -> void:
	var end := side == "end"
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "forward_plus", "the renderer is Forward+")
	var night: Node3D = load("res://main.tscn").instantiate()
	var env: Environment = (night.get_node("WorldEnvironment") as WorldEnvironment).environment
	check(env.glow_enabled, "glow is on in the WorldEnvironment (both projects)")
	print("GLOW intensity %.2f strength %.2f bloom %.2f hdr_threshold %.2f blend_mode %d" % [env.glow_intensity, env.glow_strength, env.glow_bloom, env.glow_hdr_threshold, env.glow_blend_mode])
	var ball := night.get_node("Ball") as MeshInstance3D
	var trails := night.find_children("*", "Trail3D", true, false)
	check(trails.size() == (1 if end else 0), "%d Trail3D in the scene (%s)" % [trails.size(), "end: one" if end else "start: none"])
	root.add_child(night)
	await _frames(2)
	var start_pos := ball.position
	if end:
		var trail := trails[0] as Trail3D
		check(trail.get_parent() == ball, "the Trail3D is a child of the ball")
		check(is_equal_approx(trail.width, 0.5) and is_equal_approx(trail.lifetime, 1.0), "width %.2f and lifetime %.2f (defaults 0.3 and 0.2)" % [trail.width, trail.lifetime])
		check(trail.limit_mode == Trail3D.LIMIT_MODE_LIFETIME, "limit_mode is Time (the default)")
		check(trail.mesh_alignment == LineBase3D.MESH_ALIGNMENT_BILLBOARD, "mesh_alignment is Billboard (the default)")
		check(trail.material_mode == LineBase3D.MATERIAL_MODE_CUSTOM, "material_mode is Custom (2)")
		var gradient := trail.color_gradient
		check(gradient != null and gradient.sample(0.0).a == 1.0 and gradient.sample(1.0).a == 0.0, "color_gradient fades from opaque (head) to transparent (tail)")
		var material := trail.material
		check(material is ShaderMaterial, "material is a ShaderMaterial")
		var code := (material as ShaderMaterial).shader.code
		check(code.contains("EMISSION = COLOR.rgb * 3.0;") and not code.contains("unshaded"), "the shader writes EMISSION = COLOR.rgb * 3.0 and is not unshaded (an unshaded shader ignores EMISSION)")
		check(code.contains("CUSTOM0") and code.contains("ALPHA = COLOR.a;"), "the shader keeps the billboard code and the alpha of the vertex colour")
		check(trail.emitting, "emitting is true (the default)")
		# the trail collects its points in RenderingServer's frame_pre_draw signal (trail_3d.cpp _ensure_frame_pre_draw_connection), which a headless run never emits: emit it per frame here
		for i in 150:
			await process_frame
			RenderingServer.frame_pre_draw.emit()
		var moved := ball.position.distance_to(start_pos)
		print("BALL moved %.2f m from its start after 150 frames, at %s" % [moved, ball.position])
		check(moved > 1.0, "the ball flies (AnimationPlayer autoplay)")
		var length := trail.get_current_length()
		print("TRAIL current length after 150 frames %.3f m" % length)
		check(length > 0.5, "the trail has a length while the ball flies (%.2f m)" % length)
		trail.emitting = false
		for i in 30:
			await process_frame
			RenderingServer.frame_pre_draw.emit()
		var stopped := trail.get_current_length()
		print("TRAIL length 30 frames after emitting = false: %.3f m (head stays where it was; the tail catches up)" % stopped)
		trail.emitting = true
		check(trail.get_current_length() == 0.0, "setting emitting to true clears the trail (length %.3f m)" % trail.get_current_length())
		# the trail's own colour: a value above 1.0 is kept as a property, but not supported (the vertex colour is stored in 8 bits per channel)
		trail.color = Color(4, 4, 4, 1)
		print("COLOR set to (4, 4, 4): the property keeps %s; trail_3d.cpp _encode_color clamps each channel to 0..255 before the shader sees it" % trail.color)
		trail.color = Color(1, 1, 1, 1)
	else:
		await _frames(150)
		print("BALL moved %.2f m from its start after 150 frames, at %s" % [ball.position.distance_to(start_pos), ball.position])
		check(ball.position.distance_to(start_pos) > 1.0, "the ball flies (AnimationPlayer autoplay)")
	check(ball.position.y > 0.6, "the ball flies above the floor (y %.2f; the floor is at 0, the ball radius 0.3)" % ball.position.y)
	# the Trail3D class on this engine: defaults, the property list the Inspector draws, the material-mode copy
	var fresh := Trail3D.new()
	print("DEFAULT emitting=%s limit_mode=%d lifetime=%.2f max_length=%.2f width=%.2f color=%s mesh_alignment=%d material_mode=%d tiling_mode=%d tiling_multiplier=%.2f pin_uv=%s min_section_length=%.2f" % [
		fresh.emitting, fresh.limit_mode, fresh.lifetime, fresh.max_length, fresh.width, fresh.color, fresh.mesh_alignment, fresh.material_mode, fresh.tiling_mode, fresh.tiling_multiplier, fresh.pin_uv, fresh.min_section_length])
	check(is_equal_approx(fresh.lifetime, 0.2) and is_equal_approx(fresh.width, 0.3) and fresh.emitting and fresh.mesh_alignment == 1 and fresh.material_mode == 0 and fresh.limit_mode == 0, "defaults: lifetime 0.2, width 0.3, emitting, Billboard, Default material mode, limit Time")
	for p in ClassDB.class_get_property_list("Trail3D", true):
		print("INSPECTOR %s %s (usage %d, hint %d '%s')" % ["section" if p["usage"] & (PROPERTY_USAGE_CATEGORY | PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SUBGROUP) else "property", p["name"], p["usage"], p["hint"], p["hint_string"]])
	var klass := "Trail3D"
	var chain := []
	while klass != "":
		chain.append(klass)
		klass = ClassDB.get_parent_class(klass)
	print("INHERITS %s" % " > ".join(chain))
	print("SHOWN lifetime=%s max_length=%s material=%s pin_uv=%s (limit Time, material mode Default, tiling Tile)" % [_shown(fresh, "lifetime"), _shown(fresh, "max_length"), _shown(fresh, "material"), _shown(fresh, "pin_uv")])
	check(_shown(fresh, "lifetime") and not _shown(fresh, "max_length") and not _shown(fresh, "material") and _shown(fresh, "pin_uv"), "in the Inspector (limit Time, material mode Default, tiling Tile): lifetime and pin_uv shown; max_length and material hidden")
	fresh.limit_mode = Trail3D.LIMIT_MODE_MAX_LENGTH
	check(not _shown(fresh, "lifetime") and _shown(fresh, "max_length"), "limit_mode Length shows max_length and hides lifetime")
	fresh.limit_mode = Trail3D.LIMIT_MODE_LIFETIME
	fresh.material_mode = LineBase3D.MATERIAL_MODE_CUSTOM
	check(_shown(fresh, "material"), "material_mode Custom shows the material property")
	# The copy of the built-in trail shader is an editor feature: Godot 4.8 makes it only while the editor edits the scene, so the Inspector's Material
	# slot fills when you pick Custom there. In a running game (this check) switching to Custom copies nothing, and a script sets its own material.
	check(fresh.material == null, "outside the editor, switching to Custom copies nothing (the built-in shader is copied by the editor)")
	fresh.free()
	night.queue_free()
	finished = true
