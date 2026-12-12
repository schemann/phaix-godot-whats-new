extends SceneTree
## Step 02, Game view canvas item editing: the checks of the start and the end project.
##   godot --headless --path . -s tests/run_tests.gd
## The Game view's tools change nodes of the RUNNING game only, so start and end are identical copies: the scene runs, every node the step
## names exists, the knight and the chest stand on the same line, the knight idles and the flames flicker.

var failures := 0
var side := "start" ## this project's side of the step: the start and the end project each hold their own copy


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _initialize() -> void:
	Engine.max_fps = 60 ## a headless run has no frame cap: 60 frames a second, so a frame count is the time the scene plays (the scene scripts move by delta)
	print("ENGINE %s step 02 %s" % [Engine.get_version_info()["string"], side])
	var dungeon: Node2D = load("res://main.tscn").instantiate()
	root.add_child(dungeon)
	for n in ["WallTop", "WallMid", "Floor", "Torch1", "Torch2", "Chest", "Knight"]:
		check(dungeon.has_node(n), "the scene has the node %s" % n)
	var knight: AnimatedSprite2D = dungeon.get_node("Knight")
	var chest: Sprite2D = dungeon.get_node("Chest")
	var floor_sprite: Sprite2D = dungeon.get_node("Floor")
	var knight_h := knight.sprite_frames.get_frame_texture("idle", 0).get_height() * knight.scale.y
	var chest_h := chest.texture.get_height() * chest.scale.y
	var knight_feet := knight.position.y + knight_h * 0.5
	var chest_feet := chest.position.y + chest_h * 0.5
	check(absf(knight_feet - chest_feet) < 0.5, "the knight and the chest stand on one line (feet at y %.0f and %.0f)" % [knight_feet, chest_feet])
	check(knight_feet > floor_sprite.position.y and knight_feet < floor_sprite.position.y + floor_sprite.region_rect.size.y * floor_sprite.scale.y, "their feet are on the floor (floor from y %.0f)" % floor_sprite.position.y)
	var frames_seen := {}
	var flame: Polygon2D = dungeon.get_node("Torch1/Flame")
	var scales := []
	for i in 90:
		await process_frame
		frames_seen[knight.frame] = true
		scales.append(flame.scale.x)
	check(frames_seen.size() == 4, "the knight idles through %d frames" % frames_seen.size())
	scales.sort()
	check(scales[-1] - scales[0] > 0.05, "the flame flickers (scale %.3f to %.3f)" % [scales[0], scales[-1]])
	var wall_bottom: float = (dungeon.get_node("WallMid") as Sprite2D).position.y + 16 * 8
	check(absf(wall_bottom - floor_sprite.position.y) < 0.5, "the floor begins where the wall ends (y %.0f)" % wall_bottom)
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)
