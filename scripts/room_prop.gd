extends Node2D
## One prop. 0x72 art where the pack has it; flames, tents and bedrolls are drawn on the 3x grid.

const PX := Sprites.SCALE
const FPS := 8.0
const OWN := {"anvil": 1, "bucket": 1, "grindstone": 4} # our art in assets/props/ -> frames in the strip
const CLOTH := {"blue": Color(0.3, 0.42, 0.66), "green": Color(0.32, 0.5, 0.3), "tan": Color(0.68, 0.52, 0.34), "red": Color(0.6, 0.2, 0.22)}
const OUTER := Color(0.95, 0.4, 0.12)
const INNER := Color(1.0, 0.86, 0.36)

var art := ""
var lift := 0.0 # raises the art, for things standing on a crate

var _frame := 0
var _time := 0.0


func _ready() -> void:
	_time = randf() * 4.0
	var sprite: Node2D
	if art == "campfire" or art == "candle" or art == "altar":
		material = unshaded() # flames glow, room lighting must not dim them
		if art == "altar":
			z_index = -1 # the skull and candles stand on it
			set_process(false)
		return
	if art.begins_with("tent") or art.begins_with("bedroll"):
		if art.begins_with("bedroll"):
			z_index = -1 # flat on the floor
		set_process(false)
		return
	set_process(false)
	var height: float
	if ResourceLoader.exists(Sprites.DIR + art + "_idle_anim_f0.png"):
		sprite = Sprites.make(art)
		height = (sprite as AnimatedSprite2D).sprite_frames.get_frame_texture("idle", 0).get_height()
	else:
		var s := Sprite2D.new()
		var file := art if art != "coin" else "coin_anim_f0"
		s.texture = load("res://assets/props/%s.png" % art if OWN.has(art) else Sprites.DIR + file + ".png")
		s.hframes = OWN.get(art, 1)
		s.scale = Vector2(PX, PX)
		height = s.texture.get_height()
		sprite = s
	sprite.position.y = 24.0 - height * PX * 0.5 - lift # stands on the bottom of its 48px cell
	add_child(sprite)


func _process(delta: float) -> void:
	_time += delta
	var f := int(_time * FPS)
	if f != _frame:
		_frame = f
		queue_redraw()


## Rect in art pixels; y counts up from the prop's base.
func _px(x: int, y: int, w: int, h: int, col: Color) -> void:
	draw_rect(Rect2(x * PX, 24.0 - lift - (y + h) * PX, w * PX, h * PX), col)


func _draw() -> void:
	var kind := art.get_slice("_", 0)
	match kind:
		"altar": # 48x34 art pixels over its 144x96 collider
			var stone := Color(0.52, 0.48, 0.52)
			var dark := stone.darkened(0.45)
			var blood := Color(0.78, 0.04, 0.08)
			_px(-24, 0, 48, 4, dark) # step
			_px(-23, 3, 46, 1, stone)
			_px(-18, 4, 36, 14, stone.darkened(0.2)) # pedestal
			_px(-18, 4, 3, 14, dark)
			_px(15, 4, 3, 14, dark)
			_px(-7, 4, 14, 18, blood.darkened(0.35)) # cloth
			_px(-7, 4, 2, 18, Color(0.85, 0.66, 0.28))
			_px(5, 4, 2, 18, Color(0.85, 0.66, 0.28))
			_px(-2, 9, 4, 6, Color(0.85, 0.66, 0.28)) # sigil
			_px(-24, 18, 48, 12, stone) # slab
			_px(-24, 18, 48, 2, dark)
			_px(-24, 29, 48, 2, stone.lightened(0.3))
			_px(-13, 21, 26, 7, blood) # pool
			_px(-10, 23, 20, 3, blood.lightened(0.25))
			_px(-12, 12, 2, 9, blood) # drips
			_px(10, 15, 2, 6, blood)
		"candle":
			_px(-1, 0, 3, 5, Color(0.86, 0.82, 0.7))
			_px(-2, 0, 5, 1, Color(0.6, 0.55, 0.45))
			var tall := 2 + _frame % 2
			_px(0 if _frame % 3 else -1, 5, 2, tall, OUTER)
			_px(0, 5, 1, tall + 1, INNER)
		"campfire":
			_px(-9, 0, 18, 2, Color(0.3, 0.29, 0.33)) # stones
			_px(-7, 1, 14, 2, Color(0.36, 0.2, 0.12)) # logs
			_px(-5, 3, 10, 1, Color(0.5, 0.28, 0.15))
			for i in 8:
				var h := 9 - absi(i * 2 - 7) + (_frame * 5 + i * 7) % 4
				_px(i - 4, 3, 1, maxi(h, 1), OUTER)
				if i > 1 and i < 6:
					_px(i - 4, 3, 1, maxi(h - 4, 1), INNER)
			_px((_frame * 3) % 7 - 3, 13 + _frame % 5, 1, 1, INNER) # spark
		"tent":
			var cloth: Color = CLOTH[art.get_slice("_", 1)]
			for y in 24:
				var half := 24 - y
				_px(-half, y, half * 2, 1, cloth.darkened(0.25) if y % 6 == 0 else cloth)
				_px(-half, y, 2, 1, cloth.lightened(0.25))
				if y < 15:
					_px(-int((15 - y) * 0.5), y, 15 - y, 1, Color(0.07, 0.05, 0.08)) # opening
			_px(-1, 23, 2, 3, Color(0.36, 0.2, 0.12)) # pole
		"bedroll":
			var roll: Color = CLOTH[art.get_slice("_", 1)]
			_px(-11, 0, 22, 9, roll.darkened(0.35))
			_px(-10, 1, 20, 8, roll)
			_px(-10, 1, 5, 8, Color(0.85, 0.82, 0.74)) # pillow
			_px(-4, 1, 1, 8, roll.lightened(0.3))


static func unshaded() -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return mat
