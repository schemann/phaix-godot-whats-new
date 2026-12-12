extends Sprite2D
## A knight that bobs up and down on the spot; how far, in pixels, is set in the Inspector.

@export var bob_height: float = 12.0

var base_y: float = 0.0
var time: float = 0.0


func _ready() -> void:
	base_y = position.y


func _process(delta: float) -> void:
	time += delta
	position.y = base_y + sin(time * 2.5) * bob_height
