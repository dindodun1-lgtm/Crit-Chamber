@tool
extends RefCounted
## Static designs for the non-fight rooms. Same fields as room_layouts.gd, plus:
## props (art only; blocking ones also get a "prop" solid), look (theme overrides), ambient and
## lights, and station: the spot where E opens the choice box.

const LAYOUTS := preload("res://scripts/room_layouts.gd")
const WARM := Color(1.0, 0.72, 0.4)


static func _solid(x: float, y: float, w: float, h: float) -> Dictionary:
	return {"rect": Rect2(x, y, w, h), "kind": "prop"}


static func _prop(art: String, x: float, y: float, lift := 0.0) -> Dictionary:
	return {"art": art, "pos": Vector2(x, y), "lift": lift}


static func _light(x: float, y: float, radius: float, color := WARM, energy := 0.9) -> Dictionary:
	return {"pos": Vector2(x, y), "radius": radius, "color": color, "energy": energy}


static func shop() -> Dictionary:
	return {
		"name": "Shop", "spawn": Vector2(0, 200),
		"solids": LAYOUTS._cell_walls() + [
			LAYOUTS._crate(-96, -180, 192), _solid(-96, -290, 192, 110), # stall: nobody gets behind the counter
			_solid(96, -290, 96, 158), _solid(-144, -290, 48, 158), # workshop at both ends of it
			LAYOUTS._crate(-400, -290, 96), LAYOUTS._crate(-400, -242), LAYOUTS._crate(304, -290, 96), LAYOUTS._crate(352, -242),
		],
		"props": [
			_prop("dwarf_m", 0, -222),
			_prop("anvil", 122, -156), _prop("bucket", 170, -156), _prop("grindstone", -124, -156),
			_prop("flask_big_red", -72, -155, 42), _prop("flask_big_blue", -24, -155, 42), _prop("flask_big_green", 24, -155, 42), _prop("candle", 72, -155, 42),
			_prop("flask_big_yellow", -376, -217, 42), _prop("candle", 376, -217, 42),
			_prop("candle", -180, -262), _prop("candle", 180, -262),
		],
		"look": {"floor_tint": Color(1.45, 1.12, 0.8), "floor_tiles": [1], "wall_tint": Color(1.2, 1.0, 0.85), "faces": [{"tex": "wall_banner_yellow"}]},
		"ambient": Color(0.6, 0.52, 0.5),
		"lights": [_light(0, -170, 330), _light(376, -230, 200), _light(-180, -250, 200), _light(180, -250, 200)],
		"station": {"pos": Vector2(0, -132), "text": "E  Trade"},
	}


static func gambler() -> Dictionary:
	return {
		"name": "Gambler", "spawn": Vector2(0, 200),
		"solids": LAYOUTS._cell_walls() + [LAYOUTS._crate(-72, -48, 144), _solid(-24, -110, 48, 62)],
		"props": [
			_prop("wizzard_m", 0, -92),
			_prop("coin", -48, -23, 42), _prop("coin", -20, -23, 38), _prop("candle", 48, -23, 42),
			_prop("candle", -300, -200), _prop("candle", 300, -200), _prop("candle", -300, 200), _prop("candle", 300, 200),
			_prop("candle", -190, -30), _prop("candle", 190, -30),
		],
		"look": {"floor_tint": Color(0.95, 0.72, 1.05), "floor_tiles": [1, 1, 1, 2], "wall_tint": Color(0.85, 0.7, 0.95), "faces": [{"tex": "wall_banner_yellow"}, {"tex": "wall_banner_red"}]},
		"ambient": Color(0.4, 0.34, 0.48),
		"lights": [_light(48, -60, 260), _light(-300, -200, 170), _light(300, -200, 170), _light(-300, 200, 170), _light(300, 200, 170), _light(-190, -30, 140), _light(190, -30, 140)],
		"station": {"pos": Vector2(0, 0), "text": "E  Play"},
	}


static func shrine() -> Dictionary:
	var red := Color(1.0, 0.3, 0.25)
	return {
		"name": "Shrine", "spawn": Vector2(0, 200),
		"solids": LAYOUTS._cell_walls() + [
			_solid(-72, -170, 144, 96), # the altar: drawn by its prop, so no random wall art lands on it
			LAYOUTS._column(-200, -120), LAYOUTS._column(200, -120), LAYOUTS._column(-200, 90), LAYOUTS._column(200, 90),
		],
		"props": [
			_prop("altar", 0, -98),
			_prop("skull", 0, -121, 30), _prop("candle", -54, -121, 30), _prop("candle", 54, -121, 30),
			_prop("candle", -110, -50), _prop("candle", 110, -50),
		],
		"look": {"floor_tint": Color(1.0, 0.5, 0.52), "floor_tiles": [1, 1, 5], "wall_tint": Color(1.0, 0.6, 0.6),
			"faces": [{"tex": "wall_fountain_mid_red_anim_f0", "base": "wall_fountain_basin_red_anim_f0"}, {"tex": "wall_banner_red"}]},
		"ambient": Color(0.42, 0.3, 0.36),
		"lights": [_light(0, -110, 330, red, 1.1), _light(-110, -50, 150), _light(110, -50, 150), _light(-260, -250, 180, red), _light(260, -250, 180, red)],
		"station": {"pos": Vector2(0, -74), "text": "E  Approach"},
	}


static func crypt() -> Dictionary:
	var cold := Color(0.45, 0.8, 1.0)
	return {
		"name": "Crypt", "spawn": Vector2(0, 200),
		"solids": LAYOUTS._cell_walls() + [
			_solid(-24, -24, 48, 48),
			LAYOUTS._wall(-290, -180, 144, 60), LAYOUTS._wall(146, -180, 144, 60), LAYOUTS._wall(-290, 110, 144, 60), LAYOUTS._wall(146, 110, 144, 60),
		],
		"props": [
			_prop("chest_full_open_anim_f0", 0, 0),
			_prop("skull", -218, -149, 24), _prop("skull", 218, -149, 24), _prop("skull", -218, 141, 24), _prop("skull", 218, 141, 24),
			_prop("skull", -90, 60), _prop("skull", 110, -40), _prop("skull", 60, 100),
			_prop("candle", -60, -30), _prop("candle", 60, -30),
		],
		"look": {"floor_tint": Color(0.62, 0.95, 1.15), "floor_tiles": [2, 3, 4, 5, 6, 7, 8], "wall_tint": Color(0.7, 0.85, 1.0), "faces": [{"tex": "wall_hole_1"}, {"tex": "wall_hole_2"}]},
		"ambient": Color(0.36, 0.42, 0.52),
		"lights": [_light(0, -10, 240), _light(-330, -230, 230, cold), _light(330, -230, 230, cold), _light(0, 240, 260, cold, 0.5)],
		"station": {"pos": Vector2(0, 0), "text": "E  Inspect"},
	}


## The campsite: a clearing between rocks, pitched differently in each act theme.
## The anvil, bucket and grindstone stand in the same place behind every fire.
static func camp(theme_name: String) -> Dictionary:
	var solids: Array = [LAYOUTS._wall(-640, -460, 300, 240), LAYOUTS._wall(340, -460, 300, 240), LAYOUTS._wall(-640, 220, 300, 240), LAYOUTS._wall(340, 220, 300, 240), _solid(-24, -24, 48, 48),
		_solid(-120, -120, 96, 48), _solid(72, -120, 48, 48)]
	var props: Array = [_prop("campfire", 0, 0), _prop("anvil", -98, -96), _prop("bucket", -46, -96), _prop("grindstone", 96, -96)]
	var lights: Array = [_light(0, -6, 420, Color(1.0, 0.62, 0.3), 1.25)]
	var ambient := Color(0.4, 0.44, 0.62)
	var look := {}
	match theme_name:
		"stone": # ruined hall, two tents
			solids += [_solid(-300, -124, 144, 48), _solid(156, -124, 144, 48), LAYOUTS._column(-180, 150), LAYOUTS._column(180, 150)]
			props += [_prop("tent_blue", -228, -100), _prop("tent_blue", 228, -100), _prop("bedroll_blue", -110, 40), _prop("bedroll_blue", 110, 40)]
		"mossy": # by a spring
			solids += [_solid(156, -44, 144, 48), LAYOUTS._crate(-300, 60)]
			props += [_prop("tent_green", 228, -20), _prop("bedroll_green", -120, 20), _prop("bedroll_green", 120, 110), _prop("flask_big_green", -276, 85, 42)]
			look = {"faces": [{"tex": "wall_fountain_mid_blue_anim_f0", "base": "wall_fountain_basin_blue_anim_f0"}, {"tex": "wall_goo", "base": "wall_goo_base"}]}
			lights.append(_light(0, -440, 420, Color(0.4, 0.8, 1.0), 0.7))
			ambient = Color(0.38, 0.5, 0.5)
		"cracked": # supply camp among rubble
			solids += [_solid(-72, -204, 144, 48), LAYOUTS._crate(-280, -60, 96), LAYOUTS._crate(-280, -12), LAYOUTS._crate(200, 60, 96)]
			props += [_prop("tent_tan", 0, -180), _prop("bedroll_tan", 130, -30), _prop("skull", 160, 160), _prop("candle", -232, -35, 42)]
			lights.append(_light(-232, -60, 180))
			ambient = Color(0.52, 0.44, 0.5)
		"blood": # uneasy camp ringed with candles
			solids += [_solid(-300, 36, 144, 48), LAYOUTS._column(-150, -160), LAYOUTS._column(150, -160)]
			props += [_prop("tent_red", -228, 60), _prop("bedroll_red", 120, 20), _prop("skull", 0, -180), _prop("skull", 80, 120), _prop("skull", 250, -60)]
			for p: Vector2 in [Vector2(-90, -170), Vector2(90, -170), Vector2(230, 120)]:
				props.append(_prop("candle", p.x, p.y))
				lights.append(_light(p.x, p.y, 150))
			ambient = Color(0.44, 0.32, 0.42)
	return {"name": "Camp (%s)" % theme_name, "spawn": Vector2(0, 170), "solids": solids, "props": props, "look": look,
		"ambient": ambient, "lights": lights, "station": {"pos": Vector2.ZERO, "text": "E  Sit by the fire"}}


static func all() -> Array[Dictionary]:
	return [shop(), gambler(), shrine(), crypt(), camp("stone"), camp("mossy"), camp("cracked"), camp("blood")]
