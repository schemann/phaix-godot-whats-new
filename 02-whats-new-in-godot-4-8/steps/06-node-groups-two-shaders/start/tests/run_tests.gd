extends SceneTree
## Step 06 (node groups in 3D): the checks of the start and the end project, run headless in the step project:
##   godot --headless --path . -s tests/run_tests.gd
## Start: each shader holds its own copy of the glow nodes. End: both use the one group glow_group.tres.

var failures := 0
var side := "start" ## this project's side of the step: the start and the end project each hold their own copy
var finished := false ## set by the last line of _run: a script error that ends _run early must not read as RESULT OK
const FRAG := VisualShader.TYPE_FRAGMENT


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	Engine.max_fps = 60 ## a headless run has no frame cap: 60 frames a second, so a frame count is the time the scene plays (the scene scripts move by delta)
	print("ENGINE %s step 06 %s" % [Engine.get_version_info()["string"], side])
	await _run()
	check(finished, "the checks ran to their last line")
	print("RESULT %s failures=%d" % ["OK" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)


func _kinds(shader: VisualShader) -> Dictionary:
	var kinds := {}
	for id in shader.get_node_list(FRAG):
		var node := shader.get_node(FRAG, id)
		var key := node.get_class()
		kinds[key] = int(kinds.get(key, 0)) + 1
	return kinds


func _run() -> void:
	var grouped := side == "end"
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "forward_plus", "the renderer is Forward+")
	var yard: Node3D = load("res://main.tscn").instantiate()
	root.add_child(yard)
	var groups := []
	for who in ["Crystal", "StonePillar"]:
		var obj := yard.get_node(who) as MeshInstance3D
		var material := obj.get_surface_override_material(0) as ShaderMaterial
		var shader := material.shader as VisualShader
		check(shader.mode == Shader.MODE_SPATIAL, "%s: a spatial VisualShader" % who)
		var code := shader.get_code()
		var kinds := _kinds(shader)
		print("KINDS %s %s" % [who, kinds])
		check(code.contains("uniform vec4 glow_color") and code.contains("uniform float pulse_speed"), "%s: the Parameters glow_color and pulse_speed are in the shader itself" % who)
		var group_nodes := int(kinds.get("VisualShaderNodeGroup", 0))
		if grouped:
			check(group_nodes == 1, "%s: one Group node" % who)
			check(kinds.get("VisualShaderNodeInput", 0) == 3, "%s: the Input nodes TIME, NORMAL and VIEW stay in the shader (RC 1: a group function cannot read them itself, an Input TIME inside a loaded group generates 0.0)" % who)
			check(not kinds.has("VisualShaderNodeFresnel") and not kinds.has("VisualShaderNodeFloatFunc") and not kinds.has("VisualShaderNodeMultiplyAdd"), "%s: no copied glow node (Fresnel, Sin, Multiply Add) left in the shader" % who)
			for id in shader.get_node_list(FRAG):
				var node := shader.get_node(FRAG, id)
				if node is VisualShaderNodeGroup:
					groups.append((node as VisualShaderNodeGroup).group)
		else:
			check(group_nodes == 0, "%s: no Group node (its own copy of the glow)" % who)
			check(kinds.get("VisualShaderNodeFresnel", 0) == 1 and kinds.get("VisualShaderNodeFloatFunc", 0) == 1 and kinds.get("VisualShaderNodeMultiplyAdd", 0) == 1 and kinds.get("VisualShaderNodeInput", 0) == 3, "%s: the glow nodes are in the shader: Fresnel, Sin, Multiply Add, and the Input nodes TIME, NORMAL, VIEW" % who)
		var time_lines := []
		for line in code.split("\n"):
			if line.contains("TIME") or line.contains("n_out10p0 ="):
				time_lines.append(line.strip_edges())
		print("TIME in the generated code of %s: %s" % [who, time_lines])
		check(code.contains("= TIME;"), "%s: the generated code reads TIME (the glow pulses)" % who)
		var zero := RegEx.create_from_string("(?m)^\\s*float n_out\\d+p0 = 0\\.0;$")
		check(zero.search(code) == null, "%s: no node of the glow generates a constant 0.0 (an Input TIME inside a loaded group does on RC 1)" % who)
		print("CODE %s\n%s" % [who, code])
		# nothing floats: the lowest point of the mesh sits on the floor
		var bottom := obj.position.y + obj.mesh.get_aabb().position.y
		check(absf(bottom) < 0.001, "%s stands on the floor (lowest point y %.3f)" % [who, bottom])
	if grouped:
		var group: VisualShaderGroup = groups[0]
		check(groups[0] == groups[1] and group.resource_path == "res://glow_group.tres", "both use the one group, glow_group.tres")
		var ports := []
		for i in group.input_port_count:
			ports.append("%s:%d" % [group.get_input_port_name(i), group.get_input_port_type(i)])
		var outs := []
		for i in group.output_port_count:
			outs.append("%s:%d" % [group.get_output_port_name(i), group.get_output_port_type(i)])
		print("GROUP name '%s' inputs %s outputs %s" % [group.group_name, ports, outs])
		var forbidden := 0
		var kinds := {}
		for id in group.get_node_list():
			var node := group.get_node(id)
			kinds[node.get_class()] = int(kinds.get(node.get_class(), 0)) + 1
			if node is VisualShaderNodeParameter or node is VisualShaderNodeVaryingSetter or node is VisualShaderNodeVaryingGetter:
				forbidden += 1
		print("GROUP nodes %s" % kinds)
		check(forbidden == 0, "no Parameter or Varying node inside the group")
		check(kinds.get("VisualShaderNodeFresnel", 0) == 1 and kinds.get("VisualShaderNodeInput", 0) == 0, "the Fresnel is inside the group; no Input node (TIME, NORMAL, VIEW come through its ports)")
		var names := []
		var types_ok := true
		for entry in ports:
			var parts: PackedStringArray = entry.split(":")
			names.append(parts[0])
			var want: Array = {"color": [4, 5], "speed": [0], "time": [0], "normal": [4], "view": [4]}.get(parts[0], [])
			types_ok = types_ok and want.has(int(parts[1]))
		check(_sorted(names) == _sorted(["color", "speed", "time", "normal", "view"]) and types_ok and outs == ["glow:4"], "the group has the input ports color (vec3 or vec4: Make Group takes the ColorParameter's vec4), speed, time, normal, view and the output port glow: %s %s" % [ports, outs])
	# the per-object values come from each material, not from the group
	var crystal := (yard.get_node("Crystal") as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
	var stone := (yard.get_node("StonePillar") as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
	check(crystal.get_shader_parameter("glow_color") != stone.get_shader_parameter("glow_color") and crystal.get_shader_parameter("pulse_speed") != stone.get_shader_parameter("pulse_speed"), "the two materials have their own glow_color (%s, %s) and pulse_speed (%s, %s)" % [
		crystal.get_shader_parameter("glow_color"), stone.get_shader_parameter("glow_color"), crystal.get_shader_parameter("pulse_speed"), stone.get_shader_parameter("pulse_speed")])
	var cam := yard.get_node("Camera3D") as Camera3D
	var before := cam.position
	await _frames(120)
	check(cam.position.distance_to(before) > 0.1, "the camera drifts (%.2f m in 120 frames)" % cam.position.distance_to(before))
	finished = true


## The port list in name order: Make Group orders the ports by the inner ports they feed, so the test checks the set, not the order.
func _sorted(list: Array) -> Array:
	var copy := list.duplicate()
	copy.sort()
	return copy
