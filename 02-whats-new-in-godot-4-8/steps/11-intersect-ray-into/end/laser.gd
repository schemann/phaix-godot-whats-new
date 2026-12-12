extends Node3D
## A laser from the turret to the target: the ray's hit point is marked and its position and normal are shown.

@onready var turret: Node3D = $Turret
@onready var target: Node3D = $Target
@onready var marker: Node3D = $Marker
@onready var beam: Node3D = $Beam
@onready var readout: Label = $Hud/Readout
var query := PhysicsRayQueryParameters3D.new()
var hit := PhysicsIntersectRayResult3D.new()

func _physics_process(_delta: float) -> void:
	var from := turret.global_position
	query.from = from
	query.to = target.global_position
	if not get_world_3d().direct_space_state.intersect_ray_into(query, hit):
		return
	show_hit(from, hit.position, hit.normal)

## Aims the turret, stretches the beam to the point, puts the marker there and writes the numbers.
func show_hit(from: Vector3, point: Vector3, normal: Vector3) -> void:
	turret.look_at(point)
	beam.look_at_from_position(from.lerp(point, 0.5), point)
	beam.scale.z = from.distance_to(point)
	marker.global_position = point
	readout.text = "position (%.2f, %.2f, %.2f)\nnormal (%.2f, %.2f, %.2f)" % [point.x, point.y, point.z, normal.x, normal.y, normal.z]
