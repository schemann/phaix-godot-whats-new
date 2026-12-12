extends SceneTree
## Step 11: the time of 100000 ray queries with intersect_ray (a Dictionary) and with intersect_ray_into (one reused result), 3 runs each, alternating
## which goes first. Both read position and normal after every query. One ray, one box, a hit every time.
##   godot --headless --path <project> -s <abs>/bench/bench_11.gd
## bench/bench_11.sh runs it with Jolt Physics and with GodotPhysics3D and prints the medians.

const QUERIES := 100000
const RUNS := 3


func _initialize() -> void:
	print("ENGINE %s physics_engine=%s" % [Engine.get_version_info()["string"], ProjectSettings.get_setting("physics/3d/physics_engine")])
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	body.add_child(shape)
	root.add_child(body)
	await physics_frame
	await physics_frame
	var space := body.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(Vector3(-5, 0.2, 0.1), Vector3(5, 0.2, 0.1))
	var hit := PhysicsIntersectRayResult3D.new()
	var times := {"dictionary": [], "into": []}
	var checksum := {"dictionary": 0.0, "into": 0.0}
	_run_dictionary(space, query, 2000)
	_run_into(space, query, hit, 2000)
	for run in RUNS:
		var order := ["dictionary", "into"] if run % 2 == 0 else ["into", "dictionary"]
		for which: String in order:
			var t0 := Time.get_ticks_usec()
			var sum := _run_dictionary(space, query, QUERIES) if which == "dictionary" else _run_into(space, query, hit, QUERIES)
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			times[which].append(ms)
			checksum[which] = sum
			print("RUN %d %-10s %.1f ms for %d queries, %.3f us per query" % [run + 1, which, ms, QUERIES, ms * 1000.0 / QUERIES])
	for which: String in times:
		var t: Array = times[which]
		t.sort()
		print("SUMMARY %-10s median %.1f ms (min %.1f, max %.1f, spread %.1f percent of the median) checksum %.3f" % [which, t[1], t[0], t[2], 100.0 * (t[2] - t[0]) / t[1], checksum[which]])
	var d: Array = times["dictionary"]
	var i: Array = times["into"]
	print("RATIO into / dictionary (medians) %.3f" % (i[1] / d[1]))
	quit(0)


func _run_dictionary(space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D, n: int) -> float:
	var sum := 0.0
	for k in n:
		var hit := space.intersect_ray(query)
		var p: Vector3 = hit["position"]
		var normal: Vector3 = hit["normal"]
		sum += p.x + normal.x
	return sum


func _run_into(space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D, hit: PhysicsIntersectRayResult3D, n: int) -> float:
	var sum := 0.0
	for k in n:
		space.intersect_ray_into(query, hit)
		sum += hit.position.x + hit.normal.x
	return sum
