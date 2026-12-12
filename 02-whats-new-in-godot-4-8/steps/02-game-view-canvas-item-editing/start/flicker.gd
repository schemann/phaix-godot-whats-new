extends Polygon2D
## A torch flame that flickers: its size breathes a little, each torch at its own time.

var time: float = 0.0


func _process(delta: float) -> void:
	time += delta
	scale = Vector2.ONE * (1.0 + 0.1 * sin(time * 11.0 + global_position.x))
