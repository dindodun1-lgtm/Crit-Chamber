extends Node2D
## Props, lighting and the E prompt of a non-fight room (data: room_sets.gd).

const PROP := preload("res://scripts/room_prop.gd")
const REACH := 85.0

static var _glow: GradientTexture2D

var _station: Dictionary = {}
var _prompt: Label
var _lights: Array[PointLight2D] = []
var _time := 0.0
var props: Array[Node2D] = [] # in layout order; event_scene.gd animates them
var surge := 1.0 # light strength, raised for a moment by event scenes


func setup(layout: Dictionary) -> void:
	y_sort_enabled = true # props overlap characters by depth
	_station = layout.station
	for p: Dictionary in layout.props:
		var prop: Node2D = PROP.new()
		prop.art = p.art
		prop.lift = p.lift
		prop.position = p.pos
		add_child(prop)
		props.append(prop)
	var shade := CanvasModulate.new()
	shade.color = layout.ambient
	add_child(shade)
	for l: Dictionary in layout.lights:
		var light := PointLight2D.new()
		light.texture = _glow_texture()
		light.texture_scale = l.radius / 128.0
		light.color = l.color
		light.energy = l.energy
		light.set_meta("energy", l.energy)
		light.position = l.pos
		add_child(light)
		_lights.append(light)
	_prompt = Label.new()
	_prompt.text = _station.text
	_prompt.z_index = 30
	_prompt.material = PROP.unshaded()
	_prompt.add_theme_constant_override("outline_size", 8)
	_prompt.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05))
	_prompt.add_theme_font_size_override("font_size", 20)
	add_child(_prompt)
	_prompt.reset_size()
	_prompt.visible = false


func station_pos() -> Vector2:
	return _station.pos


## First prop drawn with this art.
func prop(art: String) -> Node2D:
	for p in props:
		if p.art == art:
			return p
	return null


func in_reach(pos: Vector2) -> bool:
	return pos.distance_to(_station.pos) <= REACH


## Shown just below the player's feet.
func show_prompt(on: bool, player_pos: Vector2) -> void:
	_prompt.visible = on
	_prompt.position = player_pos + Vector2(-_prompt.size.x * 0.5, 34)


func _process(delta: float) -> void:
	_time += delta
	for i in _lights.size():
		var flicker := sin(_time * 7.0 + i * 2.1) * 0.05 + sin(_time * 17.0 + i) * 0.03
		_lights[i].energy = _lights[i].get_meta("energy") * (1.0 + flicker) * surge


static func _glow_texture() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(0, 0, 0, 1))
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 256
		_glow.height = 256
	return _glow
