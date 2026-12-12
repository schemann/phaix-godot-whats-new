extends Node3D
## The camera of the decal proof sways from side to side while it drifts in, the same path in every renderer (fixed fps: the same frames).

var t := 0.0


func _ready() -> void:
	_place()


func _process(delta: float) -> void:
	t += delta
	_place()


func _place() -> void:
	$Camera3D.position = Vector3(sin(t * 0.6) * 1.8, 4.2 - t * 0.05, 7.5 - t * 0.12 + cos(t * 0.6) * 0.8)
	$Camera3D.look_at(Vector3(0, 0.3, 0))
