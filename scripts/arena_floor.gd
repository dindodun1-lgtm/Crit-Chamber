extends Node2D

## 0x72 stone floor tiled at 3x, darkened so sprites stand out.
const HALF := Vector2(640, 460)
const MARGIN := 80.0
const TINT := Color(0.6, 0.6, 0.68)

var _tile: Texture2D = load(Sprites.DIR + "floor_1.png")


func _ready() -> void:
	z_index = -2
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	var ext := HALF + Vector2(MARGIN, MARGIN)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(Sprites.SCALE, Sprites.SCALE))
	draw_texture_rect(_tile, Rect2(-ext / Sprites.SCALE, ext * 2.0 / Sprites.SCALE), true, TINT)
