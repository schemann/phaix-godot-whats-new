extends Decal

const SIZE := 1024
const BRUSH := 72
@onready var ball: Node3D = $"../Ball"
var canvas := DrawableTexture2D.new()
var brush: Texture2D

func _ready() -> void:
	brush = texture_albedo
	canvas.setup(SIZE, SIZE, DrawableTexture2D.DRAWABLE_FORMAT_RGBA8, Color(1, 0.45, 0.1, 0))
	texture_albedo = canvas

func _process(_delta: float) -> void:
	var p := to_local(ball.global_position) / size + Vector3(0.5, 0.5, 0.5)
	var at := Vector2i(Vector2(p.x, p.z) * SIZE) - Vector2i(BRUSH, BRUSH) / 2
	canvas.blit_rect(Rect2i(at, Vector2i(BRUSH, BRUSH)), brush)
