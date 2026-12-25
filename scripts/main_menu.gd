extends Control
## Title screen: dungeon backdrop with a campfire and embers, title and buttons on the left.

const UI := preload("res://scripts/ui.gd")
const PROP := preload("res://scripts/room_prop.gd")
const GAME := "res://scenes/main.tscn"
const CELL := 16.0 * Sprites.SCALE
const CONTROLS := [
	["WASD", "Move"], ["Space", "Dash"], ["Left click", "Attack"], ["Q / Right click", "Swap weapon"],
	["1 / 2", "Pick a weapon"], ["R", "Reload"], ["E", "Interact"], ["Tab / I", "Inventory and pause"],
]

# held here: a texture only loaded inside _draw is freed before it renders
var _floor: Texture2D = load(Sprites.DIR + "floor_1.png")
var _wall: Texture2D = load(Sprites.DIR + "wall_mid.png")
var _banner: Texture2D = load(Sprites.DIR + "wall_banner_red.png")

var play_button: Button
var controls_popup: ColorRect

var _scene := Node2D.new() # campfire and columns, kept right of the menu
var _glow: TextureRect
var _embers := CPUParticles2D.new()
var _time := 0.0


func _ready() -> void:
	RenderingServer.set_default_clear_color(UI.VOID)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_glow = _radial(Color(1.0, 0.5, 0.15, 0.38), Color(1.0, 0.3, 0.05, 0.0))
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.size = Vector2(760, 760)
	add_child(_glow)
	add_child(_scene)
	for x in [-190, 190]:
		var column := Sprite2D.new()
		column.texture = load(Sprites.DIR + "column.png")
		column.scale = Vector2(5, 5)
		column.position = Vector2(x, -90)
		_scene.add_child(column)
	var knight := Sprites.make("knight_m")
	knight.scale = Vector2(5, 5)
	knight.position = Vector2(-85, -20)
	_scene.add_child(knight)
	var fire: Node2D = PROP.new()
	fire.art = "campfire"
	fire.scale = Vector2(1.8, 1.8)
	fire.position = Vector2(30, 0)
	_scene.add_child(fire)
	_embers.amount = 70
	_embers.lifetime = 7.0
	_embers.preprocess = 7.0
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.direction = Vector2.UP
	_embers.spread = 25.0
	_embers.gravity = Vector2(6, -12)
	_embers.initial_velocity_min = 20.0
	_embers.initial_velocity_max = 70.0
	_embers.scale_amount_min = 2.0
	_embers.scale_amount_max = 4.0
	_embers.color = Color(1.0, 0.55, 0.2, 0.8)
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 0.4, 0.3, 0.0))
	_embers.color_ramp = fade
	add_child(_embers)
	var vignette := _radial(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.85))
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)
	_build_menu()
	_build_controls()
	resized.connect(_layout)
	_layout()


func _build_menu() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.offset_left = 80
	col.add_theme_constant_override("separation", 14)
	add_child(col)
	var title := Label.new()
	title.text = "CRIT & CHAMBER"
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 1.1
	title.add_theme_font_override("font", bold)
	title.add_theme_font_size_override("font_size", 60)
	title.add_theme_color_override("font_color", Color(0.97, 0.9, 0.74))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	title.add_theme_constant_override("shadow_offset_y", 5)
	col.add_child(title)
	for bar: Array in [[UI.GOLD, 3], [Color(0.66, 0.12, 0.17), 2]]:
		var line := ColorRect.new()
		line.color = bar[0]
		line.custom_minimum_size = Vector2(420, bar[1])
		line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(line)
	var gap := Control.new()
	gap.custom_minimum_size.y = 18
	col.add_child(gap)
	play_button = _entry(col, "PLAY", func() -> void: get_tree().change_scene_to_file(GAME))
	_entry(col, "CONTROLS", func() -> void: controls_popup.visible = true)
	_entry(col, "QUIT", func() -> void: get_tree().quit())


func _entry(col: VBoxContainer, text: String, action: Callable) -> Button:
	var b := UI.button(text, action, 280)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size", 22)
	col.add_child(b)
	return b


func _build_controls() -> void:
	controls_popup = ColorRect.new()
	controls_popup.color = Color(0, 0, 0, 0.65)
	controls_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(controls_popup)
	var box := UI.popup(controls_popup)
	box.add_child(UI.label("CONTROLS", 26, 420, UI.GOLD))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	box.add_child(grid)
	for row: Array in CONTROLS:
		grid.add_child(UI.label(row[0], 17, 170, UI.GOLD, false))
		grid.add_child(UI.label(row[1], 17, 220, Color(0.93, 0.91, 0.86), false))
	box.add_child(UI.button("Close", func() -> void: controls_popup.visible = false, 420))
	controls_popup.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if controls_popup.visible and event.is_action_pressed("ui_cancel"):
		controls_popup.visible = false


func _layout() -> void:
	_scene.position = Vector2(size.x * 0.74, size.y * 0.64)
	_glow.position = _scene.position - _glow.size * 0.5
	_embers.position = Vector2(size.x * 0.5, size.y + 10.0)
	_embers.emission_rect_extents = Vector2(size.x * 0.5, 8)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_glow.modulate.a = 1.0 + sin(_time * 7.0) * 0.08 + sin(_time * 17.0) * 0.05


## Wall across the top third, slate floor below.
func _draw() -> void:
	var wall_h := ceilf(size.y * 0.36 / CELL) * CELL
	var s := Sprites.SCALE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	draw_texture_rect(_floor, Rect2(0, wall_h / s, size.x / s, (size.y - wall_h) / s), true, Color(0.55, 0.6, 0.82))
	draw_texture_rect(_wall, Rect2(0, 0, size.x / s, wall_h / s), true, Color(0.8, 0.66, 0.74))
	draw_set_transform(Vector2.ZERO)
	for i in range(1, int(size.x / (CELL * 4))):
		draw_texture_rect(_banner, Rect2(i * CELL * 4, wall_h - CELL * 2, CELL, CELL), false)


func _radial(inner: Color, outer: Color) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, inner)
	g.set_color(1, outer)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var rect := TextureRect.new()
	rect.texture = tex
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
