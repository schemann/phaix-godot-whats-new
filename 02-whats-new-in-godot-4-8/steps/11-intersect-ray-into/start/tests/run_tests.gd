extends SceneTree
## Step 11, intersect_ray_into: the checks of the start and the end project.
##   godot --headless --path . -s tests/run_tests.gd
## The picture is the same on both sides. A probe node placed right after the scene's root in the tree runs its own physics process in the same
## tick as laser.gd (the root first, then the probe, before the target's animation moves on), asks the same question with intersect_ray and
## the checks compare the marker, the beam and the label with that answer.

var failures := 0
var side := "start" ## this project's side of the step: the start and the end project each hold their own copy
var scene: Node3D
var samples: Array[Dictionary] = []
var ticks := 0
var first_hit: Object = null
var same_object := true


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _on_tick() -> void:
	ticks += 1
	if scene.get("hit") != first_hit:
		same_object = false
	if ticks < 20 or ticks % 6 != 0:
		return
	var turret: Node3D = scene.get_node("Turret")
	var target: Node3D = scene.get_node("Target")
	var query := PhysicsRayQueryParameters3D.create(turret.global_position, target.global_position)
	var truth := scene.get_world_3d().direct_space_state.intersect_ray(query)
	if truth.is_empty():
		return
	samples.append({
		"position": truth["position"], "normal": truth["normal"], "marker": (scene.get_node("Marker") as Node3D).global_position,
		"label": (scene.get_node("Hud/Readout") as Label).text, "beam": (scene.get_node("Beam") as Node3D).scale.z,
		"from": turret.global_position, "tick": ticks, "target": target.global_position,
	})


func _initialize() -> void:
	Engine.max_fps = 60 ## a headless run has no frame cap: 60 frames a second, so a frame count is the time the scene plays (the scene scripts move by delta)
	print("ENGINE %s step 11 %s" % [Engine.get_version_info()["string"], side])
	var end := side == "end"
	print("PHYSICS 3D engine setting: %s" % ProjectSettings.get_setting("physics/3d/physics_engine"))
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	first_hit = scene.get("hit")
	var probe_script := GDScript.new()
	probe_script.source_code = "extends Node\nsignal ticked\nfunc _physics_process(_delta: float) -> void:\n\tticked.emit()\n"
	probe_script.reload()
	var probe := Node.new()
	probe.set_script(probe_script)
	scene.add_child(probe)
	scene.move_child(probe, 0)
	probe.connect("ticked", _on_tick)
	check(("hit" in scene) == end, "laser.gd %s a member `hit` (a PhysicsIntersectRayResult3D kept and reused)" % ("holds" if end else "does not hold"))
	if end:
		check(scene.get("hit") is PhysicsIntersectRayResult3D, "that member is a PhysicsIntersectRayResult3D")
	for i in 260:
		await physics_frame
	check(samples.size() > 20, "%d samples of the hit" % samples.size())
	var worst_marker := 0.0
	var wrong_text := 0
	var worst_beam := 0.0
	var min_z := 99.0
	var max_z := -99.0
	var normals := {}
	for i in samples.size():
		var s: Dictionary = samples[i]
		var p: Vector3 = s["position"]
		var n: Vector3 = s["normal"]
		var want := "position (%.2f, %.2f, %.2f)\nnormal (%.2f, %.2f, %.2f)" % [p.x, p.y, p.z, n.x, n.y, n.z]
		worst_marker = maxf(worst_marker, (s["marker"] as Vector3).distance_to(p))
		worst_beam = maxf(worst_beam, absf(float(s["beam"]) - (s["from"] as Vector3).distance_to(p)))
		if s["label"] != want:
			wrong_text += 1
			print("LABEL differs at tick %d: \"%s\" vs \"%s\"" % [s["tick"], String(s["label"]).replace("\n", " | "), want.replace("\n", " | ")])
		min_z = minf(min_z, (s["target"] as Vector3).z)
		max_z = maxf(max_z, (s["target"] as Vector3).z)
		normals[snappedf(n.z, 0.1)] = true
		if i == 0 or i == 10 or i == 25:
			print("SAMPLE tick %d position (%.3f, %.3f, %.3f) normal (%.3f, %.3f, %.3f) label \"%s\" beam length %.3f target z %.2f" % [
				s["tick"], p.x, p.y, p.z, n.x, n.y, n.z, String(s["label"]).replace("\n", " | "), float(s["beam"]), (s["target"] as Vector3).z])
	check(worst_marker < 0.001, "the marker stands on the hit of the probe's own intersect_ray (worst %.5f m)" % worst_marker)
	check(wrong_text == 0, "the label reads the hit's position and normal (%d of %d samples differ)" % [wrong_text, samples.size()])
	check(worst_beam < 0.001, "the beam is as long as the way from the turret to the hit (worst %.5f m)" % worst_beam)
	if end:
		check(same_object, "the reused result object stays the same object over all %d physics ticks" % ticks)
	check(max_z - min_z > 4.0, "the target slides: its z ranges %.2f to %.2f" % [min_z, max_z])
	check(normals.size() >= 5, "the normal changes as the target turns (%d distinct z values, to 0.1)" % normals.size())
	# nothing floats: the stand and the target box stand on the floor (top of the floor shape is y 0)
	var floor_shape: CollisionShape3D = scene.get_node("Floor/Shape")
	var stand: MeshInstance3D = scene.get_node("Stand")
	var target: Node3D = scene.get_node("Target")
	var floor_top := floor_shape.global_position.y + (floor_shape.shape as BoxShape3D).size.y * 0.5
	var stand_bottom := stand.global_position.y - (stand.mesh as BoxMesh).size.y * 0.5
	var target_bottom := target.global_position.y - ((target.get_node("Mesh") as MeshInstance3D).mesh as BoxMesh).size.y * 0.5
	check(absf(stand_bottom - floor_top) < 0.001, "the turret's stand stands on the floor (bottom %.3f, floor %.3f)" % [stand_bottom, floor_top])
	check(absf(target_bottom - floor_top) < 0.001, "the target box stands on the floor (bottom %.3f, floor %.3f)" % [target_bottom, floor_top])
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)
